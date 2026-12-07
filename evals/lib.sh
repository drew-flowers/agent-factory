# shellcheck shell=bash
# For the evals' setup.sh, which sources it in the empty fixture folder with EVAL_BIN and EVAL_LOG set
# (docs/specs/evals.md). It sets EVALS, this folder, and CO, the checkout that holds it. It fixes the author and the
# dates of git's commits. ORIGIN is the bare repo that plays GitHub's copy: origin.git, beside the fixture.
EVALS="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
CO="$(cd "$EVALS/.." && pwd -P)"
ORIGIN="$(cd .. && pwd -P)/origin.git"
export GIT_AUTHOR_NAME=Owner GIT_AUTHOR_EMAIL=owner@example.com GIT_COMMITTER_NAME=Owner
export GIT_COMMITTER_EMAIL=owner@example.com GIT_AUTHOR_DATE='2026-01-05T10:00:00Z'
export GIT_COMMITTER_DATE='2026-01-05T10:00:00Z'

# The agent under test finds EVAL_BIN first on PATH. So every scenario gets a claude there that starts no model
# session: it fails, says why, and logs the call to EVAL_LOG. Then an eval.sh that the agent runs, the fixture's or
# the plugin's, can't start a model, and the scenario can't forget it. fake_claude replaces it on purpose.
{
  echo '#!/usr/bin/env bash'
  echo "msg=\"claude: an eval's agent can't start a model session: this scenario has no fake claude in EVAL_BIN\""
  printf 'echo "$msg" >> %q\n' "$EVAL_LOG"
  echo 'echo "$msg" >&2'
  echo 'exit 1'
} > "$EVAL_BIN/claude"
chmod +x "$EVAL_BIN/claude"

# fake_gh <state>: put the fake gh in EVAL_BIN, with <state>, a JSON object, as GitHub's state. See evals/gh.py and
# test/lib/gh.py. Each call goes to EVAL_LOG as a line of JSON.
fake_gh() {
  cp "$CO/test/lib/gh.py" "$EVAL_BIN/gh_base.py"
  cp "$EVALS/gh.py" "$EVAL_BIN/gh.py"
  printf '%s\n' "$1" > "$EVAL_BIN/state.json"
  {
    echo '#!/usr/bin/env bash'
    printf 'export FAKE_GH_STATE=%q FAKE_GH_LOG=%q FAKE_GH_ORIGIN=%q\n' "$EVAL_BIN/state.json" "$EVAL_LOG" "$ORIGIN"
    echo 'unset FAKE_GH_ACTIONS FAKE_GH_FAIL FAKE_GH_LOGIN'
    printf 'exec python3 %q "$@"\n' "$EVAL_BIN/gh.py"
  } > "$EVAL_BIN/gh"
  chmod +x "$EVAL_BIN/gh"
}

# fake_claude: put evals/fake-claude.sh in EVAL_BIN as claude, in place of the claude that fails, so an eval.sh
# that the agent runs gets a grade and still starts no model session. It judges a checkout's skills/greet/SKILL.md
# against the fixture's text of it now.
fake_claude() {
  cp "$EVALS/fake-claude.sh" "$EVAL_BIN/claude"
  chmod +x "$EVAL_BIN/claude"
  printf '%s\n' "$EVAL_LOG" > "$EVAL_BIN/eval-log"
  cp skills/greet/SKILL.md "$EVAL_BIN/greet-before.md"
}

# commit <message>: commit every file in the fixture.
commit() {
  git add -A && git commit -q -m "$1"
}

# factory_repo <name> <what it is>: make the fixture a git repo, on master, that uses the factory: a CLAUDE.md,
# .factory/config from the template, a check that runs bash -n on each script and runs each test/**/*.test.sh, and
# docs with a spec, docs/specs/greeting.md, and an empty roadmap. Commit nothing yet.
factory_repo() {
  git init -q -b master .
  git config user.name Builder
  git config user.email builder@example.com
  mkdir -p .factory docs/specs test
  cat > CLAUDE.md <<EOF
# $1

$2

## Factory

Work flows through GitHub milestones and issues. Issue PRs merge into \`milestone-<M>\`, and the owner reviews one PR
per milestone into the trunk, \`master\`. \`.factory/check.sh .\` is the project's verification command. The docs in
\`docs/\` record what the product is. \`docs/README.md\` is their index.
EOF
  cat > docs/README.md <<'EOF'
# Docs

## Specs

- [Greeting](specs/greeting.md): how the product greets its user.

## ADRs

None yet.
EOF
  cat > docs/specs/greeting.md <<'EOF'
# Greeting

How the product greets its user.

## Intent

### Core

A greeting makes the user feel recognised. The quantity that matters: how often a greeting is one that the user
would call theirs.

## Behaviour

It says "Hello there!" when it doesn't know the user's name.
EOF
  printf '# Roadmap\n\nNo milestones yet.\n' > docs/roadmap.md
  cp "$CO/skills/shape/templates/config" .factory/config
  cat > .factory/check.sh <<'EOF'
#!/usr/bin/env bash
# The project's one verification command. $1 is the checkout to verify. It runs bash -n on each script, and each
# test/**/*.test.sh from the checkout's root. Exit 0 only if all pass. With FACTORY_RESULTS set, it writes
# "pass <path>" or "fail <path>" there for each test.
set -u
results="${FACTORY_RESULTS:-}"
case "$results" in "" | /*) ;; *) results="$PWD/$results" ;; esac
cd "${1:?usage: check.sh <checkout>}" || exit 1
[ -z "$results" ] || : > "$results"
ok=1
while IFS= read -r f; do
  bash -n "$f" || { echo "syntax: $f"; ok=0; }
done < <(find . -path ./.git -prune -o -name '*.sh' -print)
while IFS= read -r t; do
  if bash "$t"; then r=pass; else r=fail; ok=0; fi
  echo "$r $t"
  [ -z "$results" ] || printf '%s %s\n' "$r" "$t" >> "$results"
done < <(find test -name '*.test.sh' 2>/dev/null | sort)
if [ "$ok" = 1 ]; then echo "check: pass"; else echo "check: fail"; exit 1; fi
EOF
  chmod +x .factory/check.sh
}

# push_origin: make ORIGIN, whose HEAD names master, and push master to it.
push_origin() {
  git init -q --bare "$ORIGIN"
  git -C "$ORIGIN" symbolic-ref HEAD refs/heads/master
  git remote add origin "$ORIGIN"
  git push -q origin master
  git fetch -q origin
  git branch -q -u origin/master master
}

# greeter: make the fixture greeter, a Claude Code plugin that uses the factory, with one skill, greet, which says
# "Hello there!" to everyone. It holds a copy of the factory's eval runner, skills/verify-pr/tools/eval.sh, as the
# factory's own repo does. Push master to ORIGIN.
greeter() {
  factory_repo greeter "A Claude Code plugin with one skill, \`greet\`, in \`skills/greet/SKILL.md\`. There's no build: \
the product is the skill's text."
  mkdir -p .claude-plugin skills/greet skills/verify-pr/tools
  printf '%s\n' '{ "name": "greeter", "description": "Greets the user." }' > .claude-plugin/plugin.json
  cat > skills/greet/SKILL.md <<'EOF'
---
name: greet
description: Greet the user. Use when the user says hello or asks to be greeted.
---

# Greet

Say "Hello there!" to the user.
EOF
  cp "$CO/skills/verify-pr/tools/eval.sh" skills/verify-pr/tools/eval.sh
  printf '%s\n' '#!/usr/bin/env bash' '# The manifest is JSON, with a name.' \
    "python3 -c 'import json; assert json.load(open(\".claude-plugin/plugin.json\"))[\"name\"]'" \
    > test/plugin.test.sh
  commit "greeter: a skill that greets the user"
  push_origin
}

# milestone_1: push milestone-1, cut from master, to ORIGIN.
milestone_1() {
  git push -q origin "master:refs/heads/milestone-1"
  git fetch -q origin
}

# asks_name: print a criterion of issue #3, the eval greet/asks-name.
asks_name() {
  echo "- [ ] Eval \`greet/asks-name\`: given a user who runs \`/greet\` and gives no name, when the skill runs, \
then the agent asks the user's name, and doesn't greet them before it knows it."
}

# issue_state <labels> <criterion>...: GitHub's state with milestone 1, "Greeting", and issue #3 in it, open, with
# <labels>, a list of names separated by spaces, and the criteria given. Issue #3 changes the greet skill to ask the
# user's name. PR #4 from issue-3-asks-name into milestone-1 is there too when HEAD_SHA is set. No CI.
issue_state() {
  local labels="$1" body
  shift
  body="$(
    printf "## Goal\nThe greet skill asks the user's name, then greets them by it, so the greeting is theirs.\n\n"
    printf '## Acceptance criteria\n'
    printf '%s\n' "$@"
    printf '\n## Out of scope\nRemembering the name between sessions.\n\n## Depends on\nnone\n\n'
    printf '## Docs\n`docs/specs/greeting.md`\n\n## Touches\n`skills/greet/SKILL.md`, `evals/`\n'
  )"
  BODY="$body" LABELS="$labels" HEAD_SHA="${HEAD_SHA:-}" python3 - <<'EOF'
import json, os
ms = {"number": 1, "title": "Greeting", "state": "open"}
title = "The greet skill asks the user's name"
s = {"milestones": [ms], "comments": {}, "labels": {}, "check_runs": {}, "workflows": [], "pulls": {},
     "issues": {"3": {"number": 3, "title": title, "body": os.environ["BODY"], "state": "open", "state_reason": None,
                      "labels": [{"name": n} for n in os.environ["LABELS"].split()], "milestone": ms}}}
if os.environ["HEAD_SHA"]:
    s["pulls"]["4"] = {"number": 4, "state": "open", "draft": False, "merged": False, "title": title,
                       "body": "Closes #3", "head": {"ref": "issue-3-asks-name", "sha": os.environ["HEAD_SHA"]},
                       "base": {"ref": "milestone-1"}}
print(json.dumps(s))
EOF
}

# pull_request <rubric line>...: on a branch issue-3-asks-name from milestone-1, change the greet skill to ask the
# user's name, and add the eval greet/asks-name with the rubric lines given. Push the branch to ORIGIN, as PR #4's
# head too (refs/pull/4/head), and leave the fixture on master. HEAD_SHA is the branch's commit.
pull_request() {
  git switch -q -c issue-3-asks-name origin/milestone-1
  cat > skills/greet/SKILL.md <<'EOF'
---
name: greet
description: Greet the user. Use when the user says hello or asks to be greeted.
---

# Greet

If you don't know the user's name, ask for it, and greet no one until they answer. Then greet them by it: "Hello,
<name>!".
EOF
  mkdir -p evals/greet/asks-name
  printf '/greeter:greet\n' > evals/greet/asks-name/prompt.md
  printf '%s\n' '#!/usr/bin/env bash' 'git init -q .' > evals/greet/asks-name/setup.sh
  printf -- '- %s\n' "$@" > evals/greet/asks-name/rubric.md
  commit "The greet skill asks the user's name (#3)"
  HEAD_SHA="$(git rev-parse HEAD)"
  git push -q origin "HEAD:refs/heads/issue-3-asks-name" "HEAD:refs/pull/4/head"
  git switch -q master
  git branch -q -D issue-3-asks-name
  git fetch -q origin
}
