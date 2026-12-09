#!/usr/bin/env bash
# shellcheck disable=SC2034 # expect_status, from the sourced library, reads STATUS.
# #84: Given a run on the head that ended any other way, such as failure or cancelled, then it exits 1. It prints a
# line for each such run, with its name and conclusion.
# Each of failure, cancelled, timed_out and action_required, on a run whose name has a space, with a passing run
# beside it. Then two failed runs at once: both are named.
source "$(dirname "$0")/../lib/factory.sh"
CIWAIT="$ROOT/skills/work-issue/tools/ci-wait.sh"
for c in failure cancelled timed_out action_required; do
  ( source "$(dirname "$0")/../lib/factory.sh"
    fx_repo main on
    fx_pr 5 9
    fx_check_runs "$HEAD_SHA" '[{"name": "check", "status": "completed", "conclusion": "success"},
      {"name": "check macos", "status": "completed", "conclusion": "'"$c"'"}]'
    STATUS=0; (cd "$WORK" && FACTORY_CI_POLL=1 FACTORY_CI_WAIT=5 bash "$CIWAIT" 9) > "$OUT" 2>&1 || STATUS=$?
    expect_status 1
    grep -F "check macos" "$OUT" | grep -qF "$c" || fail "no line names the run 'check macos' and $c"
  ) || { echo "with the conclusion $c" >&2; exit 1; }
done
fx_repo main on
fx_pr 5 9
fx_check_runs "$HEAD_SHA" '[{"name": "lint", "status": "completed", "conclusion": "failure"},
  {"name": "unit", "status": "completed", "conclusion": "cancelled"},
  {"name": "docs", "status": "completed", "conclusion": "success"}]'
STATUS=0; (cd "$WORK" && FACTORY_CI_POLL=1 FACTORY_CI_WAIT=5 bash "$CIWAIT" 9) > "$OUT" 2>&1 || STATUS=$?
expect_status 1
grep -w "lint" "$OUT" | grep -qF failure || fail "no line names the run 'lint' and failure"
grep -w "unit" "$OUT" | grep -qF cancelled || fail "no line names the run 'unit' and cancelled"
exit 0
