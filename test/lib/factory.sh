# Shared helpers for tests of the factory's scripts. Source this from a *.test.sh file.
#
# Each test gets a temporary folder ($FX) holding a bare repo that plays GitHub's copy ($ORIGIN),
# a clone to work in ($WORK), and the state of a fake gh that answers only REST calls (test/lib/bin/gh).
# shellcheck shell=bash
set -u

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
GATE="$ROOT/skills/work-issue/tools/merge-gate.sh"
FX="$(mktemp -d)"
trap 'rm -rf "$FX"' EXIT
ORIGIN="$FX/origin.git"
WORK="$FX/work"
OUT="$FX/out"
STATUS=""
export FAKE_GH_STATE="$FX/gh-state.json" FAKE_GH_LOG="$FX/gh-log.jsonl" FAKE_GH_ORIGIN="$ORIGIN"
export PATH="$ROOT/test/lib/bin:$PATH"
# Keep the user's git settings and identity out of the tests.
export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1
# No automatic maintenance or gc in the fixtures: it costs processes and tests nothing (ADR 0042).
export GIT_CONFIG_COUNT=2 GIT_CONFIG_KEY_0=maintenance.auto GIT_CONFIG_VALUE_0=false \
  GIT_CONFIG_KEY_1=receive.autogc GIT_CONFIG_VALUE_1=false
export GIT_AUTHOR_NAME=test GIT_AUTHOR_EMAIL=test@example.com GIT_COMMITTER_NAME=test GIT_COMMITTER_EMAIL=test@example.com

# FX_PASS_ALL: lines for a fake check that report every file under test/ as passed, to FACTORY_RESULTS (#71).
FX_PASS_ALL='[ -z "${FACTORY_RESULTS:-}" ] || (cd "$1" && find test -type f 2>/dev/null | sed "s/^/pass /") > "$FACTORY_RESULTS"'

fail() {
  echo "FAIL: $*" >&2
  if [ -s "$OUT" ]; then echo "--- output of the last run:" >&2; cat "$OUT" >&2; fi
  exit 1
}

g() { git -C "$WORK" "$@" >/dev/null 2>&1 || fail "git $*"; }

# fx_repo [default-branch] [AUTO_MERGE]
# A repo whose default branch holds the factory's config from setup.sh's template and a check that passes, and
# reports every file under test/ as passed.
fx_repo() {
  local default="${1:-main}" auto="${2:-off}"
  git init -q --bare -b "$default" "$ORIGIN" || fail "git init"
  git clone -q "$ORIGIN" "$WORK" 2>/dev/null || fail "git clone"
  g switch -q -c "$default"
  mkdir -p "$WORK/.factory"
  sed "s/^AUTO_MERGE=.*/AUTO_MERGE=$auto/" "$ROOT/skills/shape/templates/config" > "$WORK/.factory/config"
  printf '#!/usr/bin/env bash\n%s\nexit 0\n' "$FX_PASS_ALL" > "$WORK/.factory/check.sh"
  echo "a product" > "$WORK/README.md"
  g add -A
  g commit -q -m "Start"
  g push -q -u origin "$default"
  echo '{"pulls": {}, "issues": {}, "comments": {}, "permissions": {"builder": "write"}}' > "$FAKE_GH_STATE"
  # The log exists from the start, so a test that counts calls in it reads 0 before the first call, not an error.
  : > "$FAKE_GH_LOG"
  # A factory-lock comment runs the lock workflow, as GitHub Actions does. See gh.py.
  export FAKE_GH_ACTIONS="$LOCK_WORKFLOW" FAKE_GH_ACTIONS_LOG="$FX/actions.log"
}

# fx_branch <name> [from]: create a branch on origin.
fx_branch() {
  g fetch -q origin
  g push -q origin "origin/${2:-main}:refs/heads/$1"
}

# fx_state <jq filter>: change the fake gh's state.
fx_state() {
  local tmp="$FX/state.tmp"
  jq "$@" "$FAKE_GH_STATE" > "$tmp" || fail "jq $*"
  mv "$tmp" "$FAKE_GH_STATE"
}

# fx_pr <issue> <pr> [base]
# A ready PR: branch issue-<issue>-change from base, locked acceptance tests, then an implementation.
# Issue <issue> is risk:low with no milestone, and the PR has a pass verdict for its head commit, which names the
# lock. The tests are locked with a lock tag acceptance/<issue>. FX_LOCK, which old tests set to branch or tag,
# makes no difference since locks became tags (#60).
# Sets BRANCH and HEAD_SHA.
fx_pr() {
  local n="$1" pr="$2" base="${3:-main}" lock
  fx_issue_branch "$n" "$base"
  fx_write_test "$n" 'exit 0'
  fx_commit_here "Add acceptance tests for #$n"
  g tag "acceptance/$n"; lock="refs/tags/acceptance/$n"
  g push -q origin "$lock"
  echo "change for #$n" > "$WORK/change-$n.txt"
  fx_commit_here "Implement #$n"
  fx_pr_open "$n" "$pr" "$base"
}

# fx_issue_branch <issue> [base]: start branch issue-<issue>-change from base in the clone. Sets BRANCH.
# Issue <issue> exists on the fake GitHub, so lock-tests.sh can comment on it.
fx_issue_branch() {
  BRANCH="issue-$1-change"
  fx_state --arg n "$1" '.issues[$n] //= {number: ($n | tonumber), title: "Issue \($n)", body: "", state: "open",
                                         labels: [], milestone: null}' 
  g fetch -q origin
  g switch -q -c "$BRANCH" "origin/${2:-main}"
}

# fx_write_test <issue> <body>: write the acceptance test <issue>.test.sh, a bash script with <body>.
fx_write_test() {
  mkdir -p "$WORK/test/acceptance"
  printf '#!/usr/bin/env bash\n%s\n' "$2" > "$WORK/test/acceptance/$1.test.sh"
}

# fx_commit_here <message>: commit every change in the clone on the current branch, without pushing.
fx_commit_here() { g add -A; g commit -q -m "$1"; }

# fx_newest_lock <issue>: print the name of the issue's newest lock on origin, as a verdict names it (#122): the
# amendment tag acceptance/<issue>.<k> with the highest <k>, or acceptance/<issue> when origin has no amendment.
fx_newest_lock() {
  local newest
  newest="$(git -C "$ORIGIN" for-each-ref --format='%(refname)' "refs/tags/acceptance/$1.*" \
    | sed 's#^refs/tags/##' | grep -E "^acceptance/$1\.[0-9]+$" | sort -t. -k2 -n | tail -n 1)"
  echo "${newest:-acceptance/$1}"
}

# fx_pr_open <issue> <pr> [base]: push the current branch, and open PR <pr> for its head on the fake GitHub.
# Issue <issue> is risk:low with no milestone, and the PR has a pass verdict for its head, which names the
# issue's newest lock on origin at this moment. Sets HEAD_SHA.
fx_pr_open() {
  local n="$1" pr="$2" base="${3:-main}"
  g push -q -u origin "$BRANCH"
  HEAD_SHA="$(git -C "$WORK" rev-parse HEAD)"
  git -C "$ORIGIN" update-ref "refs/pull/$pr/head" "$HEAD_SHA" || fail "update-ref"
  g switch -q --detach "origin/$base"
  fx_state --arg n "$n" --arg pr "$pr" --arg base "$base" --arg br "$BRANCH" --arg sha "$HEAD_SHA" \
    --arg lock "$(fx_newest_lock "$n")" '
    .pulls[$pr] = {number: ($pr|tonumber), state: "open", draft: false, merged: false,
                   body: "Closes #\($n)", head: {ref: $br, sha: $sha}, base: {ref: $base}}
    | .issues[$n] = {number: ($n|tonumber), state: "open", state_reason: null,
                     labels: [{name: "risk:low"}, {name: "factory:review"}], milestone: null}
    | .comments[$pr] = [{id: 1, body: "factory-verdict: pass \($sha) \($lock)"}]'
}

# fx_gate <pr> [args...]: run the gate in the clone. Sets STATUS; the output is in $OUT.
fx_gate() {
  STATUS=0
  (cd "$WORK" && bash "$GATE" "$@") > "$OUT" 2>&1 || STATUS=$?
}

expect_status() { [ "$STATUS" = "$1" ] || fail "expected exit status $1, got $STATUS"; }
expect_line() { grep -qxF -- "$1" "$OUT" || fail "no output line: $1"; }
expect_output() { grep -qF -- "$1" "$OUT" || fail "output doesn't contain: $1"; }
# state_is <jq expression that must be true>
state_is() { jq -e "$1" "$FAKE_GH_STATE" >/dev/null || fail "fake GitHub state isn't: $1"; }

# --- The trunk (#15) ---

TRUNK_SH="$ROOT/skills/work-issue/tools/trunk.sh"

# fx_commit <branch> <message>: commit every change in the clone onto <branch> on origin, then detach again.
fx_commit() {
  g add -A
  g commit -q -m "$2"
  g push -q origin "HEAD:refs/heads/$1"
  g fetch -q origin
}

# fx_on <branch>: check out <branch> from origin in the clone, detached, to change it with fx_commit.
fx_on() { g fetch -q origin; g switch -q --detach "origin/$1"; }

# fx_set <branch> <key> <value>: set a setting in <branch>'s .factory/config, replacing any line for it.
fx_set() {
  fx_on "$1"
  local f="$WORK/.factory/config"
  grep -v "^$2=" "$f" > "$f.tmp"; mv "$f.tmp" "$f"
  printf '%s=%s\n' "$2" "$3" >> "$f"
  fx_commit "$1" "Set $2 on $1"
}

# fx_config_line <branch> <line>: add a line, exactly as given, to <branch>'s .factory/config.
fx_config_line() {
  fx_on "$1"
  printf '%s\n' "$2" >> "$WORK/.factory/config"
  fx_commit "$1" "Add a config line on $1"
}

# fx_check <branch> pass|fail: make the check on <branch> pass or always fail.
fx_check() {
  fx_on "$1"
  if [ "$2" = pass ]; then
    printf '#!/usr/bin/env bash\n%s\nexit 0\n' "$FX_PASS_ALL" > "$WORK/.factory/check.sh"
  else
    printf '#!/usr/bin/env bash\nexit 1\n' > "$WORK/.factory/check.sh"
  fi
  fx_commit "$1" "Make the check $2 on $1"
}

# fx_develop_repo: the develop repo of #15. The default branch is master, with a full config plus
# BASE_BRANCH=develop and AUTO_MERGE=off. develop has a full config plus AUTO_MERGE=on.
# The check passes on develop and always fails on master.
fx_develop_repo() {
  fx_repo master off
  fx_branch develop master
  fx_set develop AUTO_MERGE on
  fx_set master BASE_BRANCH develop
  fx_check master fail
}

# fx_trunk [dir]: run trunk.sh in a folder of the clone. Sets STATUS. Standard output goes to $OUT.stdout,
# standard error to $OUT.stderr, and both to $OUT.
fx_trunk() {
  STATUS=0
  (cd "${1:-$WORK}" && bash "$TRUNK_SH") > "$OUT.stdout" 2> "$OUT.stderr" || STATUS=$?
  cat "$OUT.stdout" "$OUT.stderr" > "$OUT"
}

# expect_trunk <name>: trunk.sh exited 0 and its standard output is exactly one line, <name>.
expect_trunk() {
  expect_status 0
  [ "$(cat "$OUT.stdout")" = "$1" ] && [ "$(wc -l < "$OUT.stdout")" -eq 1 ] \
    || fail "expected trunk.sh to print one line, '$1', but it printed: $(cat "$OUT.stdout")"
}

# --- The check's environment (#20) ---

# fx_check_script <branch> <body>: make <branch>'s check a bash script with <body> as its text.
fx_check_script() {
  fx_on "$1"
  printf '#!/usr/bin/env bash\n%s\n' "$2" > "$WORK/.factory/check.sh"
  fx_commit "$1" "Change the check on $1"
}

# --- Naming the trunk (#16) ---

SETUP_SH="$ROOT/skills/shape/tools/setup.sh"
MDCODE="$ROOT/test/lib/mdcode.py"

# fx_new_repo: a new repo with nothing in it: an empty bare repo on origin and a clone of it in $WORK.
fx_new_repo() {
  git init -q --bare "$ORIGIN" || fail "git init"
  git clone -q "$ORIGIN" "$WORK" 2>/dev/null || fail "git clone"
  echo '{"pulls": {}, "issues": {}, "comments": {}, "labels": {}}' > "$FAKE_GH_STATE"
}

# fx_setup: run /shape's setup.sh on the clone, with the fake gh. Sets STATUS; the output is in $OUT.
fx_setup() {
  STATUS=0
  bash "$SETUP_SH" "$WORK" > "$OUT" 2>&1 || STATUS=$?
}

# md_code <file>: the code in a Markdown file, one line each: <line number>, a tab, then the code.
# See mdcode.py.
md_code() { python3 "$MDCODE" "$1" || fail "mdcode.py $1"; }

# --- lock-tests.sh (#23, #61) ---

LOCK_SH="$ROOT/skills/work-issue/tools/lock-tests.sh"

# fx_lock [args...]: run lock-tests.sh in the clone. Sets STATUS; the output is in $OUT. It waits
# FACTORY_LOCK_WAIT seconds for the lock tag, 20 unless the test sets it.
fx_lock() {
  STATUS=0
  (cd "$WORK" && FACTORY_LOCK_WAIT="${FACTORY_LOCK_WAIT:-20}" bash "$LOCK_SH" "$@") > "$OUT" 2>&1 || STATUS=$?
}

# fx_reject_tags: make origin act as a Claude Code cloud session's proxy does. It rejects every push that
# contains a tag, and every branch deletion.
fx_reject_tags() {
  cat > "$ORIGIN/hooks/pre-receive" <<'HOOK'
#!/bin/sh
while read -r old new ref; do
  case "$ref" in refs/tags/*) echo "tag pushes are refused: $ref" >&2; exit 1 ;; esac
  [ "$new" != 0000000000000000000000000000000000000000 ] || { echo "branch deletions are refused: $ref" >&2; exit 1; }
done
exit 0
HOOK
  chmod +x "$ORIGIN/hooks/pre-receive"
}

# fx_lock_ref tag|branch <name>: lock HEAD of the clone as tag <name> (annotated, message <name>). Old tests
# ask for a branch; since locks became tags (#60), that makes a tag too. The tag goes to origin.
fx_lock_ref() {
  g tag -a "$2" -m "$2"; g push -q origin "refs/tags/$2"
}

# fx_pr_change <issue> <pr> <file> <text>: on the PR's branch, set <file> to <text>, push, and move the
# PR's head there with a pass verdict for the new head. Sets HEAD_SHA.
fx_pr_change() {
  g switch -q "$BRANCH"
  mkdir -p "$(dirname "$WORK/$3")"
  printf '%s\n' "$4" > "$WORK/$3"
  fx_commit_here "Change $3"
  fx_pr_open "$1" "$2" main
}

# skill_step_code <skill file> <step>: the code in step <step> of a numbered list in a skill, one item a line.
# Uses mdcode.py, so it reads both code spans and lines of fenced blocks.
skill_step_code() {
  local from to
  from="$(grep -nE "^$2\. " "$1" | head -1 | cut -d: -f1)"
  to="$(grep -nE "^$(($2 + 1))\. " "$1" | head -1 | cut -d: -f1)"
  [ -n "$from" ] || fail "$1 has no step $2"
  [ -n "$to" ] || to=999999
  md_code "$1" | awk -F '\t' -v a="$from" -v b="$to" '$1 >= a && $1 < b { sub(/^[^\t]*\t/, ""); print }'
}

# skill_step_blocks <skill file> <step> <dir>: write each fenced code block in step <step> of a numbered list
# in a skill to <dir>/1.sh, <dir>/2.sh and so on, without the list item's indent. Prints how many there are.
skill_step_blocks() {
  local from to
  from="$(grep -nE "^$2\. " "$1" | head -1 | cut -d: -f1)"
  to="$(grep -nE "^$(($2 + 1))\. " "$1" | head -1 | cut -d: -f1)"
  [ -n "$from" ] || fail "$1 has no step $2"
  [ -n "$to" ] || to=999999
  mkdir -p "$3"
  sed $'s/\r$//' "$1" | awk -v a="$from" -v b="$to" -v d="$3" '
    NR < a || NR >= b { next }
    /^ *```/ {
      if (inb) { inb = 0; close(f) } else { inb = 1; n++; f = d "/" n ".sh"; match($0, /^ */); ind = RLENGTH; printf "" > f }
      next
    }
    inb { line = $0; for (i = 0; i < ind && substr(line, 1, 1) == " "; i++) line = substr(line, 2); print line > f }
    END { print n + 0 }'
}

# fill <text>: fill the factory's placeholders with this test's values: PR 9, issue 5, amendment 1.
fill() {
  sed -e 's/<PR>/9/g' -e 's/<N>/5/g' -e 's/<k>/1/g' -e 's#<latest>#acceptance/5.1#g' \
      -e 's#<ACCEPTANCE_DIR>#test/acceptance#g' -e 's/<base>/main/g' <<<"$1"
}

# ci_workflows: print each workflow file in the checkout's .github/workflows/ that mentions .factory/check.sh.
ci_workflows() {
  local f
  for f in "$ROOT"/.github/workflows/*.yml "$ROOT"/.github/workflows/*.yaml; do
    if [ -f "$f" ] && grep -qF '.factory/check.sh' "$f"; then echo "$f"; fi
  done
}

# ci_workflow_json: read the one workflow that mentions .factory/check.sh into $FX/workflow.json as JSON,
# using yamlsub.py, and set $WORKFLOW to its path. Fails unless there's exactly one.
ci_workflow_json() {
  local files=() f
  while IFS= read -r f; do files+=("$f"); done < <(ci_workflows)
  [ ${#files[@]} = 1 ] || fail "expected one workflow that runs .factory/check.sh, found ${#files[@]}: ${files[*]}"
  WORKFLOW="${files[0]}"
  python3 "$ROOT/test/lib/yamlsub.py" "$WORKFLOW" > "$FX/workflow.json" || fail "can't read $WORKFLOW"
}

# CI_JQ: jq definitions for tests of the workflow. runs_check: a step whose run has a line that is the
# command `.factory/check.sh .`, maybe after bash or ./.
# shellcheck disable=SC2034
CI_JQ='def runs_check: (.run // "") | type == "string" and (split("\n") | any(test("^[[:space:]]*(bash[[:space:]]+)?([.]/)?[.]factory/check[.]sh[[:space:]]+[.][[:space:]]*$")));'

# expect_one_refusal <line>: the gate exited 1, said NOT READY, and gave exactly one reason: <line>.
expect_one_refusal() {
  expect_status 1
  expect_line "GATE: NOT READY"
  local reasons
  reasons="$(grep -E '^- ' "$OUT")"
  [ "$reasons" = "$1" ] || fail "expected the one reason \"$1\", got: $reasons"
}

# fx_amend <issue> <k> <test body>: on the issue branch, change the issue's acceptance test to <test body>,
# commit it, and lock it as amendment tag acceptance/<issue>.<k> on origin.
fx_amend() {
  fx_write_test "$1" "$3"
  fx_commit_here "Amend acceptance tests for #$1"
  fx_lock_ref tag "acceptance/$1.$2"
}

# LOCK_LINES: the gate's lines for the rules that protect locked tests, as grep -E patterns.
# shellcheck disable=SC2034
LOCK_LINES='^- (no acceptance tests locked|acceptance/[0-9]+ adds no acceptance tests|locked test changed:|changes an acceptance test it doesn.t own:|acceptance tests amended more than twice)'

# fx_verdicts <pr> <comment>...: replace the PR's comments on the fake GitHub with these, in this order.
fx_verdicts() {
  local pr="$1"; shift
  local bodies
  bodies="$(jq -n '$ARGS.positional' --args "$@")" || fail "jq: comments"
  fx_state --arg pr "$pr" --argjson b "$bodies" '.comments[$pr] = ($b | to_entries | map({id: (.key + 1), body: .value}))'
}

# fx_pr_stale_head <issue> <pr>: a ready PR, as fx_pr makes, whose head on the fake GitHub is a newer commit
# on its branch than refs/pull/<pr>/head on origin, so the fetched head never matches. The verdict names the
# newer commit. Sets HEAD_SHA to the newer commit.
fx_pr_stale_head() {
  fx_pr "$1" "$2"
  g switch -q "$BRANCH"
  echo "more for #$1" >> "$WORK/change-$1.txt"
  fx_commit_here "More for #$1"
  g push -q origin "$BRANCH"
  HEAD_SHA="$(git -C "$WORK" rev-parse HEAD)"
  g switch -q --detach origin/main
  fx_state --arg pr "$2" --arg sha "$HEAD_SHA" --arg lock "$(fx_newest_lock "$1")" \
    '.pulls[$pr].head.sha = $sha | .comments[$pr] = [{id: 1, body: "factory-verdict: pass \($sha) \($lock)"}]'
}

# now_ms: the time in milliseconds.
now_ms() { python3 -c 'import time; print(int(time.time() * 1000))'; }

# expect_one_owner_reason <line>: the gate exited 2, said NEEDS OWNER, and gave exactly one reason: <line>.
# Trailing spaces on the reason don't count.
expect_one_owner_reason() {
  expect_status 2
  expect_line "GATE: NEEDS OWNER"
  local reasons
  reasons="$(grep -E '^- ' "$OUT" | sed 's/[[:space:]]*$//')"
  [ "$reasons" = "$1" ] || fail "expected the one reason \"$1\", got: $reasons"
}

# fx_lines <n>: print <n> numbered lines.
fx_lines() { seq 1 "$1" | sed 's/^/line /'; }

# --- The gate's own scripts (#31) ---

# fx_trunk_holds_gate: commit this checkout's merge-gate.sh and trunk.sh to main, at skills/work-issue/tools/,
# as in a repo that builds the factory itself.
fx_trunk_holds_gate() {
  fx_on main
  mkdir -p "$WORK/skills/work-issue/tools"
  cp "$ROOT/skills/work-issue/tools/merge-gate.sh" "$ROOT/skills/work-issue/tools/trunk.sh" "$WORK/skills/work-issue/tools/"
  fx_commit main "Add the gate's scripts"
}

# fx_gate_copy <name>: copy this checkout's skills/work-issue/tools/ to $FX/<name>/ and print the copy's
# merge-gate.sh, to run with GATE=... fx_gate.
fx_gate_copy() {
  mkdir -p "$FX/$1/skills/work-issue"
  cp -R "$ROOT/skills/work-issue/tools" "$FX/$1/skills/work-issue/" || fail "copy the gate"
  echo "$FX/$1/skills/work-issue/tools/merge-gate.sh"
}

# expect_no_writes: the fake GitHub got no call other than GET.
expect_no_writes() {
  local writes
  writes="$(jq -r 'select(.method != "GET") | "\(.method) \(.path)"' "$FAKE_GH_LOG")"
  [ -z "$writes" ] || fail "the gate wrote to GitHub: $writes"
}

# --- The test-lock hook (#33) ---

HOOK_SH="$ROOT/skills/shape/templates/lock-acceptance.sh"

# fx_hook <tool> <command-or-file-path>: run the hook with one tool call, as Claude Code sends it, with the
# clone as cwd. Bash and PowerShell get a command; any other tool gets a file_path. Sets STATUS; the output
# is in $OUT. ACCEPTANCE_DIR is unset, so the hook reads it only from the checkout's .factory/config.
fx_hook() {
  local input
  if [ "$1" = Bash ] || [ "$1" = PowerShell ]; then
    input="$(jq -cn --arg t "$1" --arg v "$2" --arg c "$WORK" '{tool_name: $t, tool_input: {command: $v}, cwd: $c}')"
  else
    input="$(jq -cn --arg t "$1" --arg v "$2" --arg c "$WORK" '{tool_name: $t, tool_input: {file_path: $v}, cwd: $c}')"
  fi
  STATUS=0
  (cd "$WORK" && printf '%s' "$input" | env -u ACCEPTANCE_DIR -u CLAUDE_PROJECT_DIR bash "$HOOK_SH") > "$OUT" 2>&1 || STATUS=$?
}

# fx_locked_checkout <issue>: the clone on branch issue-<issue>-change, with a test in ACCEPTANCE_DIR,
# committed, and the lock tag acceptance/<issue>, which is what the hook reads.
fx_locked_checkout() {
  fx_issue_branch "$1"
  fx_write_test "$1" 'exit 0'
  fx_commit_here "Add acceptance tests for #$1"
  g tag -a "acceptance/$1" -m "acceptance/$1"
}

# --- The lock workflow (#57) ---

LOCK_WORKFLOW="$ROOT/skills/shape/templates/factory-lock.yml"

# fx_issue <n> [state]: issue <n> exists on the fake GitHub, open unless <state> says otherwise.
fx_issue() {
  fx_state --arg n "$1" --arg st "${2:-open}" \
    '.issues[$n] = {number: ($n | tonumber), title: "Issue \($n)", body: "", state: $st, labels: [], milestone: null}'
}

# fx_permission <login> <permission>: <login> has <permission> on the repo (admin, write, read, none...).
fx_permission() { fx_state --arg l "$1" --arg p "$2" '.permissions[$l] = $p'; }

# fx_lock_event <action> <issue> <login> <body> [pr]: write an issue_comment event to $FX/event.json, as GitHub
# sends it: <action> is created, edited or deleted. With "pr" as the fifth argument, the comment is on a PR.
fx_lock_event() {
  jq -n --arg a "$1" --argjson n "$2" --arg l "$3" --arg b "$4" --arg pr "${5:-}" '{
    action: $a,
    issue: ({number: $n, state: "open", title: "Issue \($n)"}
            + (if $pr == "pr" then {pull_request: {url: "https://api.github.com/repos/o/r/pulls/\($n)"}} else {} end)),
    comment: {id: 4242, body: $b, user: {login: $l}},
    repository: {full_name: "o/r"}
  }' > "$FX/event.json" || fail "can't write the event"
}

# fx_lock_workflow [workflow]: run the step of the lock workflow whose run reads GITHUB_EVENT_PATH, with the
# event from fx_lock_event, as a workflow run would: in a fresh clone of origin's default branch, $RUNNER, not in
# the builder's clone. Sets STATUS; the output is in $OUT.
fx_lock_workflow() {
  local wf="${1:-$LOCK_WORKFLOW}"
  [ -f "$wf" ] || fail "no lock workflow at $wf"
  python3 "$ROOT/test/lib/yamlsub.py" "$wf" > "$FX/lock-workflow.json" || fail "can't read $wf"
  jq -r '[.jobs[]?.steps[]? | select(type == "object" and ((.run // "") | type == "string")
          and ((.run // "") | test("GITHUB_EVENT_PATH")))] | if length == 1 then .[0].run else error("steps: \(length)") end' \
    "$FX/lock-workflow.json" > "$FX/lock-step.sh" 2>/dev/null \
    || fail "the lock workflow needs exactly one step whose run reads GITHUB_EVENT_PATH"
  RUNNER="$FX/runner"
  rm -rf "$RUNNER"
  git clone -q "$ORIGIN" "$RUNNER" 2>/dev/null || fail "can't clone origin for the workflow run"
  STATUS=0
  (cd "$RUNNER" && GITHUB_EVENT_PATH="$FX/event.json" GITHUB_REPOSITORY=o/r GH_TOKEN=fake bash "$FX/lock-step.sh") \
    > "$OUT" 2>&1 || STATUS=$?
}

# fx_tag <name>: print the commit that origin's tag <name> points at, or nothing if there's no such tag.
fx_tag() { git -C "$ORIGIN" rev-parse -q --verify "refs/tags/$1^{commit}" 2>/dev/null; }

# fx_comments <issue>: print the bodies of the issue's comments on the fake GitHub, one JSON string a line.
fx_comments() { jq -c --arg n "$1" '(.comments[$n] // [])[] | .body' "$FAKE_GH_STATE"; }

# --- The clean-up workflow (#58) ---

# shellcheck disable=SC2034
CLEANUP_WORKFLOW="$ROOT/skills/shape/templates/factory-cleanup.yml"

# fx_pr_closed_event <merged> <head-ref> [head-repo]: write a pull_request closed event to $FX/event.json, as
# GitHub sends it for pull_request_target. <merged> is true or false. The head repo defaults to this repo, o/r;
# another name means the PR came from a fork. Run the workflow with fx_lock_workflow "$CLEANUP_WORKFLOW".
fx_pr_closed_event() {
  jq -n --argjson m "$1" --arg h "$2" --arg hr "${3:-o/r}" '{
    action: "closed",
    number: 9,
    pull_request: {number: 9, merged: $m, state: "closed",
                   head: {ref: $h, repo: {full_name: $hr}}, base: {ref: "main", repo: {full_name: "o/r"}}},
    repository: {full_name: "o/r"}
  }' > "$FX/event.json" || fail "can't write the event"
}

# fx_check_runs <sha> <json array>: the check runs on commit <sha> on the fake GitHub, each
# {"name", "status", "conclusion"} (#72).
fx_check_runs() { fx_state --arg sha "$1" --argjson runs "$2" '.check_runs[$sha] = $runs'; }

# fx_has_branch <name>: origin has branch <name>.
fx_has_branch() { git -C "$ORIGIN" rev-parse -q --verify "refs/heads/$1" >/dev/null; }

# --- The gate's refs for origin's lock tags (#120) ---

# fx_gate_lock_refs <pr> [args...]: run the gate as fx_gate does, with a git that also logs each call's arguments.
# Sets LOCK_REFS to the folder of refs that this run fetched origin's lock tags into: the gate's ref for origin's
# tag acceptance/<N> was $LOCK_REFS/acceptance/<N>.
fx_gate_lock_refs() {
  local path="$PATH"
  FX_REAL_GIT="$(command -v git)"; FX_GIT_LOG="$FX/git.log"
  export FX_REAL_GIT FX_GIT_LOG
  mkdir -p "$FX/logged-git"
  printf '%s\n' '#!/usr/bin/env bash' 'printf "%s\n" "$*" >> "$FX_GIT_LOG"' 'exec "$FX_REAL_GIT" "$@"' > "$FX/logged-git/git"
  chmod +x "$FX/logged-git/git"
  : > "$FX_GIT_LOG"
  PATH="$FX/logged-git:$PATH"; fx_gate "$@"; PATH="$path"
  LOCK_REFS="$(sed -n 's#.*refs/tags/acceptance/\*:\(refs/[^ ]*\)/acceptance/\*.*#\1#p' "$FX_GIT_LOG")"
  [ -n "$LOCK_REFS" ] && [ "$(grep -c . <<<"$LOCK_REFS")" = 1 ] \
    || fail "expected the gate to fetch origin's lock tags into refs of its own once, got: $LOCK_REFS"
}

# --- One fixture for each rule (ADR 0042) ---

# fx_save <name>: save every file of the fixture in $FX as <name>: origin, the clone, the fake GitHub's state and
# log, and the rest. A test builds the fixture for a rule once, saves it, and restores it before each case.
fx_save() {
  local snap="$FX/.snap-$1"
  rm -rf "$snap" && mkdir "$snap" || fail "save $1"
  (cd "$FX" && find . -mindepth 1 -maxdepth 1 ! -name '.snap-*' -exec cp -a {} "$snap/" \;) || fail "save $1"
}

# fx_restore <name>: put back the fixture that fx_save <name> saved, and remove what a case added since. Shell
# variables, such as BRANCH and HEAD_SHA, are the test's to keep.
fx_restore() {
  local snap="$FX/.snap-$1"
  [ -d "$snap" ] || fail "no saved fixture $1"
  (cd "$FX" && find . -mindepth 1 -maxdepth 1 ! -name '.snap-*' -exec rm -rf {} + && cp -a "$snap/." .) \
    || fail "restore $1"
}
