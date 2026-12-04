#!/usr/bin/env bash
# shellcheck disable=SC2034 # expect_status, from the sourced library, reads STATUS.
# #84: Given a run still queued or in progress after FACTORY_CI_WAIT seconds, then it exits 2 and prints a line
# that names each run still going.
# One run queued and one in progress, with a passing run beside them. FACTORY_CI_WAIT is 3 and FACTORY_CI_POLL
# is 1. The passing run isn't named as still going.
source "$(dirname "$0")/../lib/factory.sh"
fx_repo main on
fx_pr 5 9
fx_check_runs "$HEAD_SHA" '[{"name": "done run", "status": "completed", "conclusion": "success"},
  {"name": "slow one", "status": "queued", "conclusion": null},
  {"name": "slow two", "status": "in_progress", "conclusion": null}]'
STATUS=0
(cd "$WORK" && FACTORY_CI_POLL=1 FACTORY_CI_WAIT=3 bash "$ROOT/skills/work-issue/tools/ci-wait.sh" 9) > "$OUT" 2>&1 \
  || STATUS=$?
expect_status 2
expect_output "slow one"
expect_output "slow two"
! grep -qF "done run" "$OUT" || fail "the output names the run that passed"
exit 0
