#!/usr/bin/env bash
# Decide a PR with fixed rules, not a model. Reads .factory/config and .factory/check.sh from the trunk on origin,
# and runs the check on a clean checkout of the PR's head, so a PR can't change the rules that judge it.
# A PR for an issue in a milestone targets milestone-<M>. There, anything that would need the owner is a flag for
# the milestone review instead, and so is each line of the PR body that starts with "factory-choice:". The one
# exception is a refactor that changes a file in ACCEPTANCE_DIR: only the owner merges it.
# Each "factory-unrequested-rule:" line of the verdict's comment goes to the owner in the same way. Before a PR with
# one merges into a milestone branch, the gate posts the rules on the open milestone PR, if there is one.
#   merge-gate.sh <pr> [--dry-run]
# When the trunk holds the gate, each file in its skills/work-issue/tools must be in this gate's folder too, the same.
# FACTORY_GATE_RETRY_WAIT: the seconds between tries while GitHub's head of the PR differs from the fetched one.
# Default 3.
# A head with no check runs passes the CI rule only when no earlier head of the PR had a workflow run, which it reads
# as ci-wait.sh does: the runs that GitHub lists for the PR's branch.
# Exit status: 0 merged (or would merge, or merged already), 1 not ready or a call after the merge failed,
# 2 ready but needs the owner.
set -u
caller_msys="$(declare -p MSYS_NO_PATHCONV MSYS2_ARG_CONV_EXCL 2>/dev/null)"
export MSYS_NO_PATHCONV=1 MSYS2_ARG_CONV_EXCL='*'
PR="${1:?usage: merge-gate.sh <pr> [--dry-run]}"; DRY="${2:-}"
tools="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$(git rev-parse --show-toplevel)" || exit 1
own="skills/work-issue/tools"
default="$(git ls-remote --symref origin HEAD | awk '$1 == "ref:" && $3 == "HEAD" {sub("^refs/heads/", "", $2); print $2}')"
notrunk() { echo "GATE: NOT READY"; echo "- can't find the trunk: $1"; exit 1; }
[ -n "$default" ] || notrunk "origin's HEAD isn't readable"
git fetch -q --no-tags origin "+refs/heads/$default:refs/remotes/origin/$default" 2>/dev/null || notrunk "can't fetch $default"
trunk="$default"
if dconfig="$(git show "refs/remotes/origin/$default:.factory/config" 2>/dev/null)"; then
  set="$(set +u; eval "$(printf '%s\n' "$dconfig" | sed $'s/\r$//')" >/dev/null 2>&1; printf '%s' "${BASE_BRANCH-}")"
  [ -z "$set" ] || trunk="$set"
fi
if [ "$trunk" != "$default" ]; then
  git check-ref-format --branch "$trunk" >/dev/null 2>&1 || notrunk "BASE_BRANCH on $default isn't a branch name: $trunk"
  git ls-remote --exit-code --heads origin "refs/heads/$trunk" >/dev/null 2>&1 \
    || notrunk "BASE_BRANCH on $default names $trunk, but origin has no branch $trunk"
fi
R="repos/{owner}/{repo}"
pr_field() { gh api "$R/pulls/$PR" --jq "$1"; }
# list <path> <jq filter>: the filter's output for every page of the list at <path>, 100 a page.
list() { gh api --paginate "$1?per_page=100" --jq "$2"; }
base="$(pr_field .base.ref)"
branch="$(pr_field .head.ref)"
cantfetch() { echo "can't fetch PR $PR" >&2; exit 1; }
git fetch -q --no-tags origin "$trunk" "$base" || cantfetch
# head_src: what to fetch from origin for the PR's head: GitHub's pull ref, or, when GitHub didn't create it,
# the PR's head branch if the head is in this repo and the branch is on origin. A fork's branch isn't on origin.
# A merged PR may have neither, because the branch is deleted after the merge: then its head sha, which GitHub
# still serves. Fails when it's none of these.
head_src() {
  if git ls-remote --exit-code origin "refs/pull/$PR/head" >/dev/null 2>&1; then
    echo "refs/pull/$PR/head"
  elif [ "$(pr_field '(.head.repo.full_name // "") == .base.repo.full_name')" = true ] \
    && git ls-remote --heads origin "refs/heads/$branch" | awk -v r="refs/heads/$branch" '$2 == r { f = 1 } END { exit !f }'
  then
    echo "refs/heads/$branch"
  elif [ "$(pr_field .merged)" = true ]; then
    local sha
    sha="$(pr_field .head.sha)" && [ -n "$sha" ] && echo "$sha"
  else
    return 1
  fi
}
src="$(head_src)" || cantfetch
# fetch_head: fetch the PR's head from $src into refs/factory/pr-<PR>.
fetch_head() { git fetch -q --no-tags origin "+$src:refs/factory/pr-$PR"; }
fetch_head || cantfetch
# same <file> <rev:path>: the file is that blob byte for byte, or with every line ending in CRLF, as a
# Windows checkout may write it.
same() {
  local want r
  want="$(mktemp)"
  if git show "$2" > "$want" 2>/dev/null; then
    cmp -s "$1" "$want" || cmp -s "$1" <(awk '{ printf "%s\r\n", $0 }' "$want"); r=$?
  else
    r=1
  fi
  rm -f "$want"; return "$r"
}
if git cat-file -e "origin/$trunk:$own/merge-gate.sh" 2>/dev/null; then
  while IFS= read -r -d '' f; do
    f="${f#"$own/"}"
    mine="$tools/$f"; [ "$f" = merge-gate.sh ] && mine="$tools/$(basename "${BASH_SOURCE[0]}")"
    if ! same "$mine" "origin/$trunk:$own/$f"; then
      echo "GATE: NOT READY"
      echo "- this gate's $own/$f isn't $trunk's copy: run the gate from a worktree of origin/$trunk"
      exit 1
    fi
  done < <(git ls-tree -r -z --name-only "origin/$trunk" -- "$own/")
fi
. "$tools/config.sh"
. "$tools/ci-runs.sh"
. "$tools/issue-locks.sh"
. "$tools/acceptance-tests.sh"
config="$(git show "origin/$trunk:.factory/config")" || { echo "no .factory/config on $trunk" >&2; exit 1; }
unset ACCEPTANCE_TESTS DOCS_DIR SPECS_DIR ADRS_DIR SUPPRESSIONS EVALS_DIR
eval "$(printf '%s\n' "$config" | config_text)"
EVALS_DIR="${EVALS_DIR:-evals}"

for _ in 1 2 3 4 5; do
  head="$(pr_field .head.sha)"
  [ "$(git rev-parse "refs/factory/pr-$PR")" = "$head" ] && break
  sleep "${FACTORY_GATE_RETRY_WAIT:-3}"; fetch_head
done
fail=(); human=(); kind=locked; held=""; owner_only=""
add_refusal() { fail+=("$1"); }
add_owner_reason() { human+=("$1"); }
n=""; [[ "$branch" =~ ^issue-([0-9]+) ]] && n="${BASH_REMATCH[1]}"

# suppressions <file>: each line that the PR adds to <file> and that matches SUPPRESSIONS, as
# "<file>:<line number>: <text>; ". SUPPRESSIONS matches in the caller's locale. A CR at the end of a line doesn't
# count, and a line that isn't valid UTF-8 is still text.
suppressions() {
  local added
  added="$(mktemp)" || return
  git --literal-pathspecs diff --no-renames --no-color -U0 "origin/$base...$head" -- "$1" \
    | LC_ALL=C awk '/^@@ / { split($3, a, ","); n = substr(a[1], 2) + 0; h = 1; next }
           h && /^\+/ { sub(/\r$/, ""); print n "\t" substr($0, 2); n++ }' > "$added"
  LC_ALL=C cut -f2- "$added" | grep -anE -- "$SUPPRESSIONS" | LC_ALL=C cut -d: -f1 \
    | LC_ALL=C awk -F'\t' -v f="$1" 'NR == FNR { hit[$1] = 1; next }
                            hit[FNR] { printf "%s:%s: %s; ", f, $1, substr($0, length($1) + 2) }' - "$added"
  rm -f "$added"
}

# section <heading>: the lines of the "## <heading>" section of the issue body on stdin. The section ends at the next
# heading of level 1 or 2, or at the next thematic break: a line of three or more "-", of three or more "*" or of
# three or more "_", such as the "---" over the footer of each issue that the factory files. Each line loses a CR at
# its end. Bytes that aren't valid UTF-8 pass as they are.
section() {
  LC_ALL=C awk -v heading="$1" '{ sub(/\r$/, "") }
    /^##?([ \t]|$)/ { inside = ($0 ~ ("^##[ \t]+" heading "[ \t]*$")); next }
    /^[[:space:]]*(---+|\*\*\*+|___+)[[:space:]]*$/ { inside = 0; next }
    inside'
}

# risk_lines: the reasons in the issue body on stdin, one a line: the non-empty lines of its "## Risk" section. Each
# line loses white space at either end, and then one list mark, "- ", "* " or "+ ", at its start.
risk_lines() {
  section Risk | LC_ALL=C awk '{ gsub(/^[[:space:]]+|[[:space:]]+$/, ""); sub(/^[-*+]([ \t]|$)/, "")
    sub(/^[[:space:]]+/, ""); if ($0 != "") print }'
}

# named_tests: the named tests of the issue body on stdin, one a line: each path in backticks in its
# "## Locked tests" section, without the white space at either end.
named_tests() {
  section 'Locked tests' | LC_ALL=C awk '{
    while (match($0, /`+[^`]+`+/)) {
      path = substr($0, RSTART, RLENGTH); $0 = substr($0, RSTART + RLENGTH)
      gsub(/^`+[[:space:]]*|[[:space:]]*`+$/, "", path); print path
    } }'
}

# issue_body: the body of issue $n. Exits 1 when it can't read it.
issue_body() { gh api "$R/issues/$n" --jq '.body // ""' || { echo "can't read the body of issue #$n" >&2; exit 1; }; }

# in_acceptance <path>: whether the path is in ACCEPTANCE_DIR.
in_acceptance() { case "$1" in "${ACCEPTANCE_DIR%/}"/*) ;; *) return 1 ;; esac; }

# without_lock: for an issue with no lock tag on origin, set kind, the kind of the issue, as its labels say: prose or
# refactor. Without such a label, it stays locked. Reads $labels.
without_lock() {
  if grep -qx 'factory:no-lock' <<<"$labels"; then kind=prose
  elif grep -qx 'factory:refactor' <<<"$labels"; then kind=refactor
  fi
}

# owner_reason_<kind>: the reason that an issue of the kind sends its PR to the owner, when the kind gives one.
owner_reason_locked() { :; }
owner_reason_prose() { add_owner_reason "issue #$n has no locked tests"; }
owner_reason_refactor() { add_owner_reason "issue #$n is a refactor with no lock of its own"; }

# tests_due_<kind>: whether the check's results must hold a pass for each test in $held, the kind's list. Reads
# $passed and $results. A refactor's tests must pass also when the check failed or wrote no results.
tests_due_locked() { [ -n "$passed" ] && [ -s "$results" ]; }
tests_due_prose() { return 1; }
tests_due_refactor() { return 0; }

# marked_lines: a line "comment" for each comment of the PR, then each of its lines that starts with a mark of the
# verifier, "factory-verdict: " or "factory-unrequested-rule:", with no CR. Fails when it can't read the comments.
marked_lines() {
  list "$R/issues/$PR/comments" '.[] | "comment", (.body | gsub("\r"; "") | split("\n")[]
    | select(startswith("factory-verdict: ") or startswith("factory-unrequested-rule:")))'
}

# verdict_lines: each line on stdin that is a verdict.
verdict_lines() { grep -E '^factory-verdict: [a-z]+ [0-9a-f]{40}([[:space:]].*)?$'; }

# read_verdict <commit>: the verdict for <commit> is the newest verdict line that names it. Set verdict_line to that
# line, or to nothing, and rules to the unrequested rules of the comment that holds it: the text of each
# "factory-unrequested-rule:" line of it, without white space at either end. A line with no text, or with only "none",
# is no rule. Reads the output of marked_lines on stdin.
read_verdict() {
  local line
  verdict_line=""; rules=()
  while IFS= read -r line; do
    if [ -z "$verdict_line" ]; then verdict_line="$line"; else rules+=("$line"); fi
  done < <(LC_ALL=C awk -v verdict="^factory-verdict: [a-z]+ $1([[:space:]]|$)" '
    function close_comment() { if (holds != "") found = holds "\n" here; holds = here = "" }
    $0 == "comment" { close_comment(); next }
    $0 ~ verdict { holds = $0 }
    sub(/^factory-unrequested-rule:/, "") {
      gsub(/^[[:space:]]+|[[:space:]]+$/, "")
      if ($0 != "" && $0 != "none") here = here $0 "\n"
    }
    END { close_comment(); printf "%s", found }')
}

# post_unrequested_rules: when the milestone PR of $base is open, post the rules on it, unless a comment there
# already says the same: its first line and its lines that start with "- " are those of the new comment. Other lines,
# such as a footer under the comment, don't count. Exits 1, with the gate's refusal, when a call fails.
post_unrequested_rules() {
  local mpr posted body
  refuse_merge() { echo "GATE: NOT READY"; echo "- not merged, because $1"; exit 1; }
  mpr="$(gh api "$R/pulls?head={owner}:$base&base=$trunk&state=open" --jq '.[].number')" \
    || refuse_merge "the gate can't look for the open milestone PR of $base, to post the unrequested rules on it"
  [ -n "$mpr" ] || return 0
  body="factory-unrequested-rules: PR #$PR"$'\n'"$(printf -- '- %s\n' "${rules[@]}")"
  posted="$(list "$R/issues/$mpr/comments" '.[] | .body | gsub("\r"; "") | split("\n")
    | [.[0]] + (.[1:] | map(select(startswith("- ")))) | join("\u001f")')" \
    || refuse_merge "the gate can't read the comments of the milestone PR of $base, PR $mpr"
  ! LC_ALL=C grep -aqxF -- "${body//$'\n'/$'\037'}" <<<"$posted" || return 0
  gh api -X POST "$R/issues/$mpr/comments" -f body="$body" >/dev/null \
    || refuse_merge "the gate can't post the unrequested rules on PR $mpr, the milestone PR of $base"
}

# one_flag <text>: <text> as one flag, with each ";" as ",", so that the factory-flags: comment, which joins the flags
# with "; ", gives back one flag for it. Bytes that aren't valid UTF-8 pass as they are.
one_flag() { local LC_ALL=C; printf '%s' "${1//;/,}"; }

# owner_rules: ask for each rule that sends a PR to the owner, or into a milestone branch flags it. Reads $labels.
# A risk:high issue: a reason for each line of its "## Risk" section, or one that says it names no reason. It gets no
# reason that it isn't risk:low.
# A file renamed away counts under its old name.
# The docs: the specs, the ADRs, the index and the roadmap.
# Suppressions: lines that the PR adds, not removes, that match SUPPRESSIONS, a regex for a line that silences a
# tool. An empty SUPPRESSIONS turns the rule off.
# Markdown outside DOCS_DIR and EVALS_DIR: .md files that the PR adds, so a file it moves counts under its new path.
# A changed file doesn't count, and nor does one that already has a reason as a protected path or one of the docs.
# The kind of the issue: owner_reason_<kind> gives its reason. Reads $kind.
# A regex setting that grep -E can't read: PROTECTED or SUPPRESSIONS, when it isn't empty.
# Unrequested rules: a reason for each one in $rules, which is one flag.
owner_rules() {
  local hit="" docs="" sups="" mds="" f s rc body reasons line
  for s in "PROTECTED=${PROTECTED:-}" "SUPPRESSIONS=${SUPPRESSIONS:-}"; do
    [ -n "${s#*=}" ] || continue
    rc=0; grep -qE -- "${s#*=}" < /dev/null 2> /dev/null || rc=$?
    [ "$rc" != 2 ] || add_owner_reason "${s%%=*} in .factory/config isn't a regex that grep -E can read: ${s#*=}"
  done
  if [ -n "$n" ]; then
    [ "$base" != "$trunk" ] || [ "$AUTO_MERGE" = on ] || add_owner_reason "AUTO_MERGE is off"
    if grep -qx 'risk:high' <<<"$labels"; then
      body="$(issue_body)" || exit 1
      reasons=0
      while IFS= read -r line; do
        add_owner_reason "issue #$n is risk:high: $line"; reasons=1
      done < <(risk_lines <<<"$body")
      [ "$reasons" = 1 ] || add_owner_reason "issue #$n is risk:high and names no reason"
    else
      grep -qx 'risk:low' <<<"$labels" || add_owner_reason "issue #$n isn't risk:low"
    fi
    "owner_reason_$kind"
  fi
  docs_dir_defaults
  while IFS= read -r -d '' f; do
    ! grep -qE -- "$PROTECTED" <<<"$f" || hit="$hit$f "
    case "$f" in
      "${SPECS_DIR%/}"/* | "${ADRS_DIR%/}"/* | "${DOCS_DIR%/}/README.md" | "${DOCS_DIR%/}/roadmap.md") docs="$docs$f " ;;
    esac
    [ -z "${SUPPRESSIONS:-}" ] || sups="$sups$(suppressions "$f")"
  done < <(git diff --no-renames --name-only -z "origin/$base...$head")
  [ -z "$hit" ] || add_owner_reason "touches protected paths: $hit"
  [ -z "$docs" ] || add_owner_reason "touches the docs: $docs"
  [ -z "$sups" ] || add_owner_reason "adds suppressions, lines that match SUPPRESSIONS: ${sups%; }"
  while IFS= read -r -d '' f; do
    ! grep -qE -- "$PROTECTED" <<<"$f" || continue
    case "$f" in
      "${DOCS_DIR%/}"/* | "${SPECS_DIR%/}"/* | "${ADRS_DIR%/}"/* | "${EVALS_DIR%/}"/*) ;;
      *.md) mds="$mds$f " ;;
    esac
  done < <(git diff --no-renames --diff-filter=A --name-only -z "origin/$base...$head")
  [ -z "$mds" ] \
    || add_owner_reason "adds Markdown files outside DOCS_DIR ($DOCS_DIR) and EVALS_DIR ($EVALS_DIR): ${mds% }"
  for line in ${rules[@]+"${rules[@]}"}; do add_owner_reason "unrequested rule: $(one_flag "$line")"; done
}

# milestone_flags: set flags to the flags for the milestone review, and empty $human. Into a milestone branch, they
# are the rules in $human, then each line of the PR body that starts with "factory-choice:", in the order of the
# body. Each such line loses a CR at its end, and is one flag. Into the trunk there are none: a factory-choice: line sends
# nothing to the owner. Nor are there any for a PR that only the owner merges, as $owner_only says: its reasons stay
# in $human. Bytes that aren't valid UTF-8 pass as they are.
milestone_flags() {
  local body line
  flags=()
  [ "$base" != "$trunk" ] && [ -z "$owner_only" ] || return 0
  if [ ${#human[@]} -gt 0 ]; then flags=("${human[@]}"); fi
  human=()
  body="$(pr_field '.body // ""')" || { echo "can't read the body of PR $PR" >&2; exit 1; }
  while IFS= read -r line; do
    flags+=("$(one_flag "$line")")
  done < <(LC_ALL=C awk '{ sub(/\r$/, "") } /^factory-choice:/' <<<"$body")
}

# finish: the calls after the merge: remove factory:review from the issue, add factory:flagged and post the
# factory-flags: comment when there are flags, and close the issue when the base isn't the default branch. Each
# call that is already done is skipped, so a second run posts no second comment.
# Returns 1, naming each call that failed and the next step, if any failed. Reads $labels and $flags.
finish() {
  local failed=() posted
  if grep -qx 'factory:review' <<<"$labels"; then
    gh api -X DELETE "$R/issues/$n/labels/factory:review" >/dev/null || failed+=("remove factory:review from issue #$n")
  fi
  if [ ${#flags[@]} -gt 0 ]; then
    if ! grep -qx 'factory:flagged' <<<"$labels"; then
      gh api -X POST "$R/issues/$n/labels" -f 'labels[]=factory:flagged' >/dev/null \
        || failed+=("add factory:flagged to issue #$n")
    fi
    if ! posted="$(list "$R/issues/$PR/comments" '.[].body')"; then
      failed+=("read the comments of PR $PR, to post the factory-flags: comment")
    elif ! grep -q '^factory-flags:' <<<"$posted"; then
      gh api -X POST "$R/issues/$PR/comments" -f body="factory-flags: $(printf '%s; ' "${flags[@]}")" >/dev/null \
        || failed+=("post the factory-flags: comment on PR $PR")
    fi
  fi
  if [ "$base" != "$default" ]; then
    gh api -X PATCH "$R/issues/$n" -f state=closed -f state_reason=completed >/dev/null || failed+=("close issue #$n")
  fi
  [ ${#failed[@]} -gt 0 ] || return 0
  echo "GATE: MERGE NOT FINISHED"
  echo "PR $PR is merged into $base, but these calls after the merge failed:"
  printf -- '- %s\n' "${failed[@]}"
  echo "Run the gate on PR $PR again: it makes the calls that are left."
  return 1
}

# lockref <name>: origin's lock tag of that name, by the full name of the gate's ref for it, or nothing. Reads $locks.
lockref() {
  if git rev-parse -q --verify "$locks/$1^{commit}" >/dev/null 2>&1; then echo "$locks/$1"; fi
}

# on_base: the first lock's parent is a commit of the base. Reads $base_lock.
on_base() { git merge-base --is-ancestor "$base_lock^" "origin/$base"; }

# changed_blobs <commit>: the commit's change against the base: each changed file's mode and blob, before and after.
changed_blobs() {
  local from
  from="$(git merge-base "origin/$base" "$1")" || return 1
  git diff --raw --no-renames --no-abbrev -z "$from" "$1"
}

# same_change <commit> <commit>: the two commits make the same change, and it isn't empty.
same_change() {
  local a b r=1
  a="$(mktemp)"; b="$(mktemp)"
  if changed_blobs "$1" > "$a" && changed_blobs "$2" > "$b" && [ -s "$a" ] && cmp -s "$a" "$b"; then r=0; fi
  rm -f "$a" "$b"; return "$r"
}

# patch_id <commit>: print the id of the commit's patch against the base, with each changed file whole and white
# space kept. Prints nothing and returns 2 if this git's patch-id refuses --verbatim, which
# needs git 2.39 or later, and returns 1 for a patch with no id, such as an empty one.
patch_id() {
  local from b id ids="" whole=999999999
  from="$(git merge-base "origin/$base" "$1")" || return 1
  for b in '\001' '\002'; do
    id="$(git diff -U"$whole" "$from" "$1" | LC_ALL=C tr '\000' "$b" | git patch-id --verbatim 2>/dev/null)" || return 2
    [ -n "$id" ] || return 1
    ids="$ids ${id%% *}"
  done
  printf '%s\n' "$ids"
}

# judge_shape: refuse unless the PR's body closes issue $n and its base is the branch that the issue belongs on. Sets
# labels, the issue's labels.
judge_shape() {
  local m want
  pr_field '.body // ""' | grep -qiE "(closes|fixes|resolves) #$n\b" || add_refusal "PR body doesn't close #$n"
  labels="$(list "$R/issues/$n/labels" '.[].name')"
  m="$(gh api "$R/issues/$n" --jq '.milestone.number // empty')"
  want="$trunk"; [ -n "$m" ] && want="milestone-$m"
  [ "$base" = "$want" ] || add_refusal "PR targets $base, but issue #$n belongs on $want"
}

# read_locks: read origin's lock tags of issue $n. Sets locks, the prefix of the gate's refs for them, which the exit
# of the script deletes; tag, the first lock's name; base_lock, its ref, or nothing; amends, the amendments' names,
# oldest first; newest, the name of the newest lock, or "none"; and known, each name that a verdict can give, or
# nothing for an issue with no lock. For an issue with no lock tag, it sets kind, as without_lock does.
read_locks() {
  local run amendments="" newest_lock=""
  run="$(od -An -N16 -tx1 /dev/urandom | tr -d ' \n')"
  [[ "$run" =~ ^[0-9a-f]{32}$ ]] || { echo "can't name the refs for the lock tags of PR $PR" >&2; exit 1; }
  locks="refs/factory/locks/$run"
  trap 'git for-each-ref --format="delete %(refname)" "$locks/" | git update-ref --no-deref --stdin' EXIT
  fetch_lock_tags "$locks" || { echo "can't fetch the lock tags of PR $PR" >&2; exit 1; }
  read_issue_locks "$n" <<<"$(fetched_lock_names "$locks")"
  tag="acceptance/$n"; base_lock="$(lockref "$tag")"
  amends="$amendments"
  newest="${newest_lock:-$tag}"
  known="none"$'\n'"$tag"$'\n'"$amends"
  if [ -z "$newest_lock" ]; then
    without_lock
    [ "$kind" = locked ] || { newest=none; known=""; }
  fi
}

# judge_lock: judge the PR against the lock of issue $n, as read_locks sets it, or against the rules of its kind.
judge_lock() {
  local t notcommit=""
  for t in $tag $amends; do
    if git rev-parse -q --verify "$locks/$t" >/dev/null && ! git rev-parse -q --verify "$locks/$t^{commit}" >/dev/null 2>&1
    then add_refusal "lock tag $t on origin isn't a commit"; notcommit=1
    fi
  done
  [ -n "$notcommit" ] || "judge_$kind"
}

# judge_locked: judge the PR against the lock. Sets held, the files of locked tests that the check must pass.
judge_locked() {
  if [ -z "$base_lock" ]; then
    add_refusal "no acceptance tests locked ($tag is missing)"
  else
    refs="$base_lock"; for a in $amends; do refs="$refs $(lockref "$a")"; done
    latest="${refs##* }"
    [ "$(grep -c . <<<"$amends")" -le 2 ] || add_refusal "acceptance tests amended more than twice: escalate"
    if [ -z "$(git -c core.quotePath=false diff --name-only "$base_lock^" "$base_lock" -- "$ACCEPTANCE_DIR")" ]; then
      add_refusal "$tag adds no acceptance tests"
    elif ! { on_base || { [ "$(git rev-parse --is-shallow-repository)" = true ] \
                          && git fetch -q --no-tags --unshallow origin "$base" 2>/dev/null && on_base; }; } \
        || ! git diff --quiet "$base_lock^" "$base_lock" -- . ":(exclude,literal)$ACCEPTANCE_DIR"; then
      add_refusal "the tests weren't locked before the code: $tag isn't one commit on top of $base that changes only files in $ACCEPTANCE_DIR"
    else
      first="$(git rev-list --first-parent "$head" "^origin/$base" | tail -n 1)"
      if [ -z "$first" ] || ! same_change "$first" "$base_lock^{commit}"; then
        add_refusal "the first commit of the branch isn't the first lock: ${first:-the branch has none}, not $tag or a commit with its patch"
      fi
    fi
    locked="$(for t in $refs; do git -c core.quotePath=false diff --name-only "$t^" "$t" -- "$ACCEPTANCE_DIR"; done | sort -u)"
    held="$(while IFS= read -r f; do [ -n "$f" ] && git cat-file -e "$latest:$f" 2>/dev/null && printf '%s\n' "$f"; done <<<"$locked")"
    while IFS= read -r f; do
      [ -z "$f" ] && continue
      [ "$(git rev-parse -q --verify "$latest:$f")" = "$(git rev-parse -q --verify "$head:$f")" ] \
        || add_refusal "locked test changed: $f"
    done <<<"$locked"
    while IFS= read -r f; do
      [ -z "$f" ] || grep -qxF "$f" <<<"$locked" || add_refusal "changes an acceptance test it doesn't own: $f"
    done <<<"$(git -c core.quotePath=false diff --name-only "origin/$base...$head" -- "$ACCEPTANCE_DIR")"
  fi
}

# judge_prose: judge the PR of an issue with no lock, which changes only prose. It has no test that must pass.
judge_prose() {
  local f accept="" other=""
  while IFS= read -r -d '' f; do
    if in_acceptance "$f"; then accept="$accept$f "
    else case "$f" in *.md | "${EVALS_DIR%/}"/*) ;; *) other="$other$f " ;; esac
    fi
  done < <(git diff --no-renames --name-only -z "origin/$base...$head")
  [ -z "$accept" ] \
    || add_refusal "issue #$n has no locked tests, so its PR can't change files in ACCEPTANCE_DIR ($ACCEPTANCE_DIR): ${accept% }"
  [ -z "$other" ] \
    || add_refusal "issue #$n needs locked tests: its PR changes files that aren't Markdown or in EVALS_DIR ($EVALS_DIR): ${other% }"
}

# judge_refactor: judge what the PR of a refactor does to ACCEPTANCE_DIR. Each file there that it adds, changes or
# removes, and each path that it moves a file from or to, must be a named test of the issue, or the gate refuses. A
# change to a named test goes to the owner, into a milestone branch too. Sets held, each file in ACCEPTANCE_DIR at the
# head, which the check must pass.
judge_refactor() {
  local body named=() line status from to path p hit changed=""
  body="$(issue_body)" || exit 1
  while IFS= read -r line; do named+=("$line"); done < <(named_tests <<<"$body")
  while IFS= read -r -d '' status && IFS= read -r -d '' from; do
    to="$from"
    case "$status" in R*) IFS= read -r -d '' to ;; esac
    in_acceptance "$from" || in_acceptance "$to" || continue
    for path in "$from" "$to"; do
      [ "$path" = "$from" ] || in_acceptance "$path" || continue
      hit=""
      for p in ${named[@]+"${named[@]}"}; do [ "$p" != "$path" ] || hit=1; done
      if [ -z "$hit" ]; then
        add_refusal "issue #$n is a refactor, and its ## Locked tests doesn't name a file that its PR changes in ACCEPTANCE_DIR or moves there: $path"
      elif [[ " $changed" != *" $path "* ]]; then
        changed="$changed$path "
      fi
      [ "$from" != "$to" ] || break
    done
  done < <(git diff -M --name-status -z "origin/$base...$head")
  [ -z "$changed" ] \
    || { add_owner_reason "issue #$n is a refactor that changes a locked test: ${changed% }"; owner_only=1; }
  held="$(git ls-tree -r -z --name-only "$head" -- "$ACCEPTANCE_DIR" | LC_ALL=C tr '\000' '\n')"
}

# judge_verdict: judge the verdict on the PR's head, against the locks that read_locks found. Sets rules, the
# unrequested rules of the verdict that it uses.
judge_verdict() {
  local comments verdicts verdict judged now got v sha lock
  comments="$(marked_lines)"
  verdicts="$(verdict_lines <<<"$comments")"
  read_verdict "$head" <<<"$comments"
  read -r _ verdict _ judged <<<"$verdict_line"
  if [ -z "$verdict" ] && [ -n "$verdicts" ]; then
    now="$(patch_id "$head")"; got=$?
    if [ "$got" = 2 ]; then
      echo "can't compare the patch with earlier ones: a verdict carries over only with git 2.39 or later"
    elif [ -n "$now" ]; then
      while read -r _ v sha lock; do
        git cat-file -e "$sha^{commit}" 2>/dev/null || git fetch -q --no-tags origin "$sha" 2>/dev/null || continue
        [ "$(patch_id "$sha")" = "$now" ] || continue
        [ "$lock" != "$newest" ] \
          || { read_verdict "$sha" <<<"$comments"; verdict="$v"; judged="$lock"; echo "verdict carried from $sha: same patch"; }
        break
      done < <(awk '{ l[NR] = $0 } END { for (i = NR; i > 0; i--) print l[i] }' <<<"$verdicts")
    fi
  fi
  if [ -z "$verdict" ]; then add_refusal "no verdict for $head: run verify-pr"
  elif [ -z "$judged" ]; then add_refusal "the verdict names no lock: run verify-pr"
  elif [ "$judged" = "$newest" ]; then
    case "$verdict" in
      pass) ;;
      human) add_owner_reason "verifier says this needs a person" ;;
      *) add_refusal "verifier said: $verdict" ;;
    esac
  elif grep -qxF -- "$judged" <<<"$known"; then
    add_refusal "the verdict judged $judged, and $newest is newer: run verify-pr"
  else
    add_refusal "the verdict judged $judged, which isn't a lock of issue #$n on origin: run verify-pr"
  fi
}

rules=()
if [ "$(pr_field .merged)" = true ]; then
  if [ -n "$n" ]; then
    comments="$(marked_lines)" || { echo "can't read the comments of PR $PR" >&2; exit 1; }
    read -r _ _ judged _ <<<"$(verdict_lines <<<"$comments" | tail -n 1)"
    [ -z "$judged" ] || read_verdict "$judged" <<<"$comments"
    labels="$(list "$R/issues/$n/labels" '.[].name')" || { echo "can't read the labels of issue #$n" >&2; exit 1; }
    if grep -qxE 'factory:(no-lock|refactor)' <<<"$labels"; then
      newest_lock=""
      tags="$(origin_tags)" || { echo "can't read the lock tags of issue #$n" >&2; exit 1; }
      read_issue_locks "$n" <<<"$(tag_names <<<"$tags")"
      [ -n "$newest_lock" ] || without_lock
    fi
    owner_rules
    milestone_flags
    [ ${#flags[@]} -eq 0 ] || { echo "flags for the milestone review:"; printf -- '- %s\n' "${flags[@]}"; }
    if [ "$DRY" != --dry-run ]; then finish || exit 1; fi
  fi
  echo "GATE: ALREADY MERGED"; exit 0
fi

[ "$(pr_field .state)" = open ] || add_refusal "PR isn't open"
[ "$(pr_field .draft)" = false ] || add_refusal "PR is a draft"
[ "$(git rev-parse "refs/factory/pr-$PR")" = "$head" ] || add_refusal "fetched head doesn't match the PR"
git merge-base --is-ancestor "origin/$base" "$head" || add_refusal "branch is behind $base: rebase it"

if [ -z "$n" ]; then
  add_refusal "branch isn't named issue-<N>-..."
else
  judge_shape
  read_locks
  judge_lock
  judge_verdict
fi

if runs="$(check_runs "$head")"; then
  if [ -z "$runs" ]; then
    if ! earlier="$(earlier_head "$head" "$branch")"; then
      add_refusal "can't read the workflow runs of $branch"
    elif [ -n "$earlier" ]; then
      add_refusal "no CI ran on the head $head, though the earlier head $earlier had CI: push again"
    fi
  fi
  while IFS=$'\037' read -r state con _ name; do
    case "$state" in
      going) add_refusal "CI still running: $name" ;;
      failed) add_refusal "CI failed: $name ($con)" ;;
    esac
  done <<<"$runs"
else
  add_refusal "can't read the CI runs of $head"
fi

owner_rules

if [ ${#fail[@]} -eq 0 ]; then
  tmp="$(cd "$(mktemp -d)" && { pwd -W 2>/dev/null || pwd; })/pr-$PR"; script="$(mktemp)"
  git show "origin/$trunk:.factory/check.sh" > "$script"
  git worktree add -q --detach "$tmp" "$head"
  rdir="$(mktemp -d)"; results="$rdir/results"
  if (unset MSYS_NO_PATHCONV MSYS2_ARG_CONV_EXCL FACTORY_CHECK_SHARD FACTORY_CHECK_TESTS FACTORY_ONLY_TESTS; eval "$caller_msys"; FACTORY_RESULTS="$results" bash "$script" "$tmp") \
       > "$script.log" 2>&1; then
    echo "check: pass"; passed=1
    [ -s "$results" ] || add_refusal "the check reported no test results: it must write them to FACTORY_RESULTS"
  else
    add_refusal "check failed on a clean checkout"; tail -12 "$script.log"; passed=""
  fi
  if "tests_due_$kind"; then
    [ -e "$results" ] || : > "$results"
    LC_ALL=C tr -d '\r' < "$results" > "$rdir/clean"
    while IFS= read -r f; do
      [ -n "$f" ] || continue
      is_acceptance_test "$f" || continue
      if LC_ALL=C grep -aqxF -- "fail $f" "$rdir/clean"; then add_refusal "locked test didn't pass: $f"
      elif ! LC_ALL=C grep -aqxF -- "pass $f" "$rdir/clean"; then add_refusal "locked test didn't run: $f"
      fi
    done <<<"$held"
  fi
  git worktree remove --force "$tmp"; rm -rf "$script" "$script.log" "$rdir"
fi

if [ ${#fail[@]} -gt 0 ]; then
  echo "GATE: NOT READY"; printf -- '- %s\n' "${fail[@]}"; exit 1
fi
milestone_flags
if [ ${#human[@]} -gt 0 ]; then
  echo "GATE: NEEDS OWNER"; printf -- '- %s\n' "${human[@]}"
  if [ "$DRY" != --dry-run ]; then
    gh api -X POST "$R/issues/$n/labels" -f 'labels[]=factory:needs-human' >/dev/null
    gh api -X POST "$R/issues/$PR/comments" -f body="Gate passed its checks but needs the owner: $(printf '%s; ' "${human[@]}")" >/dev/null
  fi
  exit 2
fi
[ ${#flags[@]} -eq 0 ] || { echo "flags for the milestone review:"; printf -- '- %s\n' "${flags[@]}"; }
if [ "$DRY" = --dry-run ]; then echo "GATE: WOULD MERGE into $base"; exit 0; fi
[ ${#rules[@]} -eq 0 ] || [ "$base" = "$trunk" ] || post_unrequested_rules
gh api -X PUT "$R/pulls/$PR/merge" -f merge_method=squash -f sha="$head" >/dev/null || { echo "merge failed" >&2; exit 1; }
gh api -X DELETE "$R/git/refs/heads/$branch" >/dev/null || echo "merged, but couldn't delete branch $branch" >&2
finish || exit 1
echo "GATE: MERGED into $base"
