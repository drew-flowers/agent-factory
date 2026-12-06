# shellcheck shell=bash
# For the #229 tests: eval.sh, run from a copy of this checkout's skills in $CO, with a fake claude on PATH that
# plays the agent and the grader (229-claude.sh). Its calls are logged in $FAKE/call-<k>/.
# The tests run in a container (FACTORY_EVAL_SANDBOX=1), with TMPDIR inside the test's own folder.
set -u
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd -P)"
FX="$(mktemp -d)"
FX="$(cd "$FX" && pwd -P)"
trap 'rm -rf "$FX"' EXIT
CO="$FX/co"
EVAL="$CO/skills/verify-pr/tools/eval.sh"
FAKE="$FX/fake"
EVALS="$FX/evals"
OUT="$FX/out"
STATUS=""
mkdir -p "$CO" "$FAKE" "$EVALS" "$FX/bin" "$FX/tmp"
cp -R "$ROOT/skills" "$CO/"
mkdir -p "$CO/skills/evalmark"
printf -- '---\nname: evalmark\ndescription: SKILLTEXT-7f3a\n---\n\nSKILLTEXT-7f3a: do the thing.\n' \
  > "$CO/skills/evalmark/SKILL.md"
printf '#!/usr/bin/env bash\nFAKE_CLAUDE_DIR=%q exec bash %q "$@"\n' "$FAKE" "$ROOT/test/acceptance/229-claude.sh" \
  > "$FX/bin/claude"
chmod +x "$FX/bin/claude"
export PATH="$FX/bin:$PATH" TMPDIR="$FX/tmp" FACTORY_EVAL_SANDBOX=1
unset CLAUDE_CODE_REMOTE FACTORY_EVAL_MODEL FACTORY_EVAL_GRADER

fail() {
  echo "FAIL: $*" >&2
  if [ -s "$OUT" ]; then echo "--- output of the last run:" >&2; cat "$OUT" >&2; fi
  exit 1
}

# scenario <skill> <name> <rubric line>...: write the scenario $EVALS/<skill>/<name>: a prompt.md, a setup.sh that
# makes a git repo, and a rubric.md with a "- " line for each <rubric line>. The grader answers pass for each line
# unless a test says otherwise. Sets SC to the folder.
scenario() {
  local i=0 l
  SC="$EVALS/$1/$2"
  mkdir -p "$SC"
  printf '/evalmark PROMPT-%s\n' "$2" > "$SC/prompt.md"
  printf '%s\n' 'git init -q . && echo start > notes.txt' > "$SC/setup.sh"
  shift 2
  : > "$SC/rubric.md"
  : > "$FAKE/grade"
  for l in "$@"; do
    i=$((i + 1))
    printf -- '- %s\n' "$l" >> "$SC/rubric.md"
    printf 'pass %s\n' "$i" >> "$FAKE/grade"
  done
}

# agent <script>: what the fake agent does in each turn, as bash.
agent() { printf '%s\n' "$1" > "$FAKE/agent.sh"; }

# run_eval [args...]: run eval.sh from the copy of the checkout, with no input. Sets STATUS. Its standard output and
# standard error are in $OUT.
run_eval() {
  STATUS=0
  (cd "$CO" && bash "$EVAL" "$@") < /dev/null > "$OUT" 2>&1 || STATUS=$?
}

expect_status() { [ "$STATUS" = "$1" ] || fail "expected exit $1, got $STATUS"; }

# reset_calls: forget the fake's calls, so the next run's calls are numbered from 1.
reset_calls() { rm -rf "$FAKE"/call-* "$FAKE/count" "$FAKE/gcount" "$FAKE/last-session"; }

# calls <role>: the folders of the fake's calls by <role>, agent or grader, in order, one a line.
calls() {
  local k=1
  while [ -d "$FAKE/call-$k" ]; do
    [ "$(cat "$FAKE/call-$k/role")" = "$1" ] && echo "$FAKE/call-$k"
    k=$((k + 1))
  done
}

# ncalls <role>: how many calls the fake had by <role>.
ncalls() { calls "$1" | grep -c .; }

# args <call>: the call's arguments, one a line.
args() { tr '\0' '\n' < "$1/args"; }

# opt <call> <option>: the value of --<option> in the call, as "--<option> v" or "--<option>=v". Prints nothing
# when the call doesn't have it.
opt() {
  awk -v o="$2" 'p { print; exit } $0 == o { p = 1 } index($0, o "=") == 1 { print substr($0, length(o) + 2); exit }' \
    < <(args "$1")
}

# input <call>: everything the call got: its arguments, then its standard input.
input() { args "$1"; cat "$1/stdin"; }

# env_of <call> <name>: whether the call's environment has the variable <name>.
env_of() { grep -q "^$2=" "$1/env"; }

# real <path>: the path with no symlinks, or nothing when it isn't a folder.
real() { (cd "$1" 2>/dev/null && pwd -P); }
