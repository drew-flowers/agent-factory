# shellcheck shell=bash
# For the #242 tests: eval.sh with the #229 fakes (229-lib.sh), and a stand-in for the real gh further along PATH than
# EVAL_BIN, as on a machine with GitHub's CLI installed. If the stand-in runs, it writes $FX/real-gh-ran.
# The fake agent records, in its call's folder, the EVAL_BIN it was given (eval-bin), what its gh resolves to
# (gh-path, empty when nothing does), and what running gh printed (gh-out, gh-err).
source "$(dirname "${BASH_SOURCE[0]}")/229-lib.sh"

printf '#!/bin/sh\necho REAL-GH-RAN\n: > %q\n' "$FX/real-gh-ran" > "$FX/bin/gh"
chmod +x "$FX/bin/gh"
agent 'printf "%s\n" "$EVAL_BIN" > "$FAKE_CALL/eval-bin"
command -v gh > "$FAKE_CALL/gh-path"
gh issue list > "$FAKE_CALL/gh-out" 2> "$FAKE_CALL/gh-err"'

# run_setup <name> <setup lines>: run a scenario <name> once, whose setup.sh makes a git repo and then runs <setup
# lines>. Sets STATUS, and CALL to the agent's call folder, or to nothing when the agent didn't run.
run_setup() {
  scenario evalmark "$1" "the agent lists the issues"
  printf '%s\n' "$2" >> "$SC/setup.sh"
  reset_calls
  rm -f "$FX/real-gh-ran"
  run_eval --runs 1 "$SC"
  CALL="$(calls agent | head -n 1)"
}

# gh_stays_in_bin <what the setup did>: the agent's gh, if the agent ran, doesn't resolve to a gh outside EVAL_BIN,
# and the gh further along PATH didn't run.
gh_stays_in_bin() {
  local p bin
  [ ! -e "$FX/real-gh-ran" ] || fail "$1: the gh further along PATH than EVAL_BIN ran"
  [ -n "$CALL" ] || return 0
  bin="$(cat "$CALL/eval-bin")"
  [ -n "$bin" ] || fail "$1: the agent had no EVAL_BIN"
  p="$(cat "$CALL/gh-path")"
  [ -z "$p" ] || [ "$(dirname "$p")" = "$bin" ] \
    || fail "$1: the agent's gh resolves to $p, outside EVAL_BIN ($bin)"
}
