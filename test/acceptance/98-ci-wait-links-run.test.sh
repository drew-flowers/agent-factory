#!/usr/bin/env bash
# shellcheck disable=SC2034 # expect_status, from the sourced library, reads STATUS.
# #98: Given a run on the head that ended any way but success, neutral or skipped, and has a details_url, then the
# line for it contains the URL.
# "Any way but": each of failure, cancelled, timed_out, action_required, stale and startup_failure, on a run whose
# name has a space, beside a passing run. "The line for it": the output line that names the run. Then two failed
# runs at once, each with its own URL: each run's line has its own URL.
source "$(dirname "$0")/../lib/factory.sh"
CIWAIT="$ROOT/skills/work-issue/tools/ci-wait.sh"
U=https://github.com/o/r/actions/runs/123/job/456
for c in failure cancelled timed_out action_required stale startup_failure; do
  ( source "$(dirname "$0")/../lib/factory.sh"
    fx_repo main on
    fx_pr 5 9
    fx_check_runs "$HEAD_SHA" '[{"name": "check", "status": "completed", "conclusion": "success",
        "details_url": "https://github.com/o/r/actions/runs/1/job/1"},
      {"name": "check macos", "status": "completed", "conclusion": "'"$c"'", "details_url": "'"$U"'"}]'
    STATUS=0; (cd "$WORK" && FACTORY_CI_POLL=1 FACTORY_CI_WAIT=5 bash "$CIWAIT" 9) > "$OUT" 2>&1 || STATUS=$?
    expect_status 1
    grep -F "check macos" "$OUT" | grep -qF "$U" || fail "the line for 'check macos' ($c) doesn't contain $U"
  ) || { echo "with the conclusion $c" >&2; exit 1; }
done
fx_repo main on
fx_pr 5 9
fx_check_runs "$HEAD_SHA" '[{"name": "lint", "status": "completed", "conclusion": "failure",
    "details_url": "https://github.com/o/r/actions/runs/11/job/21"},
  {"name": "unit", "status": "completed", "conclusion": "cancelled",
    "details_url": "https://github.com/o/r/actions/runs/12/job/22"}]'
STATUS=0; (cd "$WORK" && FACTORY_CI_POLL=1 FACTORY_CI_WAIT=5 bash "$CIWAIT" 9) > "$OUT" 2>&1 || STATUS=$?
expect_status 1
grep -w lint "$OUT" | grep -qF "runs/11/job/21" || fail "the line for 'lint' doesn't contain its URL"
grep -w unit "$OUT" | grep -qF "runs/12/job/22" || fail "the line for 'unit' doesn't contain its URL"
exit 0
