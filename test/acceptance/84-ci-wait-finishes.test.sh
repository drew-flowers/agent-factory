#!/usr/bin/env bash
# shellcheck disable=SC2034 # expect_status, from the sourced library, reads STATUS.
# #84: Given a run that hasn't finished, and that ends success while the script waits, then it exits 0 after the
# run ends.
# The run is queued, then in progress, then ends success, a few seconds apart. FACTORY_CI_POLL is 1. "After the run
# ends": the script is still running at each change.
source "$(dirname "$0")/../lib/factory.sh"
fx_repo main on
fx_pr 5 9
fx_check_runs "$HEAD_SHA" '[{"name": "check", "status": "completed", "conclusion": "success"},
  {"name": "check macos", "status": "queued", "conclusion": null}]'
(cd "$WORK" && FACTORY_CI_POLL=1 FACTORY_CI_WAIT=120 bash "$ROOT/skills/work-issue/tools/ci-wait.sh" 9) > "$OUT" 2>&1 &
pid=$!
sleep 3
kill -0 "$pid" 2>/dev/null || fail "ci-wait.sh ended while the run was queued"
fx_check_runs "$HEAD_SHA" '[{"name": "check", "status": "completed", "conclusion": "success"},
  {"name": "check macos", "status": "in_progress", "conclusion": null}]'
sleep 3
kill -0 "$pid" 2>/dev/null || fail "ci-wait.sh ended while the run was in progress"
fx_check_runs "$HEAD_SHA" '[{"name": "check", "status": "completed", "conclusion": "success"},
  {"name": "check macos", "status": "completed", "conclusion": "success"}]'
STATUS=0; wait "$pid" || STATUS=$?
expect_status 0
exit 0
