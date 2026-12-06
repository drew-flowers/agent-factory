#!/usr/bin/env bash
# #158: Given FACTORY_CI_WAIT=18446744073709551617, or FACTORY_CI_WAIT=9223372036854775808, and CI runs that finish
# with success after 3 polls, when ci-wait.sh runs, then it exits 0 after those polls.
# Also for other values with more than 9 digits (see 158-lib.sh). Polls 1 and 2 see a run queued and one in
# progress, and poll 3 sees them both completed with success. FACTORY_CI_POLL is 1, so a wait that wrapped to 1
# second, or to a negative number, gives up with exit 2 before poll 3.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/116-lib.sh"
source "$(dirname "$0")/158-lib.sh"
ci_repo
workflows '["active"]'
runs_at 1 '[{"name": "check", "status": "queued", "conclusion": null},
  {"name": "check macos", "status": "in_progress", "conclusion": null}]'
runs_at 3 '[{"name": "check", "status": "completed", "conclusion": "success"},
  {"name": "check macos", "status": "completed", "conclusion": "success"}]'
for v in "${HUGE[@]}"; do
  : > "$FX116/polls"
  STATUS=0
  (cd "$WORK" && FACTORY_CI_POLL=1 FACTORY_CI_WAIT="$v" bash "$CIWAIT" 9) > "$OUT" 2>&1 || STATUS=$?
  [ "$STATUS" = 0 ] || fail "with FACTORY_CI_WAIT=$v, expected exit status 0, got $STATUS"
  [ "$(polls)" = 3 ] || fail "with FACTORY_CI_WAIT=$v, expected 3 polls, got $(polls)"
done
exit 0
