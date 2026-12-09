#!/usr/bin/env bash
# shellcheck disable=SC2034 # expect_status, from the sourced library, reads STATUS.
# #116: Given a repo with CI and a head with no runs, when runs appear after 3 polls and one fails, then
# ci-wait.sh exits 1.
# The repo has one active workflow. Polls 1 to 3 see no runs. From poll 4 two runs are in progress, and from poll 5
# one has ended success and the other failure. FACTORY_CI_POLL is 1. It exits 1 once it has seen the failure, and
# names the run that failed.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/116-lib.sh"
ci_repo
workflows '["active"]'
runs_at 4 '[{"name": "check", "status": "in_progress", "conclusion": null},
  {"name": "check macos", "status": "in_progress", "conclusion": null}]'
runs_at 5 '[{"name": "check", "status": "completed", "conclusion": "success"},
  {"name": "check macos", "status": "completed", "conclusion": "failure"}]'
STATUS=0
(cd "$WORK" && FACTORY_CI_POLL=1 FACTORY_CI_WAIT=120 FACTORY_CI_START=60 bash "$CIWAIT" 9) > "$OUT" 2>&1 \
  || STATUS=$?
expect_status 1
[ "$(polls)" -ge 5 ] || fail "ci-wait.sh exited after $(polls) polls, before the run failed"
expect_output "check macos"
exit 0
