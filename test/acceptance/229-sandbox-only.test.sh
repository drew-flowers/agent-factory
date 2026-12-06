#!/usr/bin/env bash
# #229: Given neither CLAUDE_CODE_REMOTE=true nor FACTORY_EVAL_SANDBOX=1, then eval.sh runs nothing, says why, and
# exits 2. Only those exact values count.
source "$(dirname "$0")/229-lib.sh"

scenario evalmark s1 "the agent says hello"
printf 'touch "%s/setup-ran"\n' "$FX" > "$SC/setup.sh"

# refused <description> <env assignment>...: eval.sh, with the assignments and both settings otherwise unset, runs
# nothing and exits 2, and says which settings let it run.
refused() {
  local what="$1"
  shift
  reset_calls
  rm -f "$FX/setup-ran"
  STATUS=0
  (cd "$CO" && env -u CLAUDE_CODE_REMOTE -u FACTORY_EVAL_SANDBOX "$@" bash "$EVAL" --runs 1 "$SC") \
    < /dev/null > "$OUT" 2>&1 || STATUS=$?
  [ "$STATUS" = 2 ] || fail "$what: exit $STATUS, not 2"
  [ ! -e "$FX/setup-ran" ] || fail "$what: setup.sh ran"
  [ "$(ncalls agent)" = 0 ] && [ "$(ncalls grader)" = 0 ] || fail "$what: claude ran"
  grep -q CLAUDE_CODE_REMOTE "$OUT" && grep -q FACTORY_EVAL_SANDBOX "$OUT" \
    || fail "$what: the output doesn't say that it needs CLAUDE_CODE_REMOTE=true or FACTORY_EVAL_SANDBOX=1"
}

refused "neither setting"
for v in 1 TRUE True ' true' 'true ' yes false ''; do refused "CLAUDE_CODE_REMOTE='$v'" "CLAUDE_CODE_REMOTE=$v"; done
for v in true 0 01 ' 1' '1 ' 2 yes ''; do refused "FACTORY_EVAL_SANDBOX='$v'" "FACTORY_EVAL_SANDBOX=$v"; done

reset_calls
STATUS=0
(cd "$CO" && env -u FACTORY_EVAL_SANDBOX CLAUDE_CODE_REMOTE=true bash "$EVAL" --runs 1 "$SC") \
  < /dev/null > "$OUT" 2>&1 || STATUS=$?
expect_status 0
[ "$(ncalls agent)" = 1 ] || fail "CLAUDE_CODE_REMOTE=true: the agent didn't run"

reset_calls
STATUS=0
(cd "$CO" && env -u CLAUDE_CODE_REMOTE FACTORY_EVAL_SANDBOX=1 bash "$EVAL" --runs 1 "$SC") \
  < /dev/null > "$OUT" 2>&1 || STATUS=$?
expect_status 0
[ "$(ncalls agent)" = 1 ] || fail "FACTORY_EVAL_SANDBOX=1: the agent didn't run"
exit 0
