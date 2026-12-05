#!/usr/bin/env bash
# shellcheck disable=SC2034 # expect_status, from the sourced library, reads STATUS.
# #116: Given a repo with CI and a head with no runs, when runs appear after 3 polls and succeed, then ci-wait.sh
# exits 0 only after they complete.
# The repo has one active workflow beside a disabled one. Polls 1 to 3 see no runs. From poll 4 the runs are queued
# and in progress, and from poll 6 they have all completed: success, neutral and skipped. FACTORY_CI_POLL is 1.
# "Only after they complete": it made at least 6 polls.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/116-lib.sh"
ci_repo
workflows '["disabled_manually", "active"]'
runs_at 4 '[{"name": "check", "status": "queued", "conclusion": null},
  {"name": "check macos", "status": "in_progress", "conclusion": null},
  {"name": "lint", "status": "queued", "conclusion": null}]'
runs_at 6 '[{"name": "check", "status": "completed", "conclusion": "success"},
  {"name": "check macos", "status": "completed", "conclusion": "neutral"},
  {"name": "lint", "status": "completed", "conclusion": "skipped"}]'
STATUS=0
(cd "$WORK" && FACTORY_CI_POLL=1 FACTORY_CI_WAIT=120 FACTORY_CI_START=60 bash "$CIWAIT" 9) > "$OUT" 2>&1 \
  || STATUS=$?
expect_status 0
[ "$(polls)" -ge 6 ] || fail "ci-wait.sh exited 0 after $(polls) polls, before the runs completed"
exit 0
