#!/usr/bin/env bash
# shellcheck disable=SC2034 # expect_status, from the sourced library, reads STATUS.
# ci-wait.sh refuses a FACTORY_CI_WAIT or FACTORY_CI_POLL that isn't a whole number of seconds, with exit 3,
# instead of waiting forever. A run is still going, so a script that ignored the value would hang: the background
# copy is killed after 10 seconds.
source "$(dirname "$0")/../lib/factory.sh"
fx_repo main on
fx_pr 5 9
fx_check_runs "$HEAD_SHA" '[{"name": "slow", "status": "queued", "conclusion": null}]'
for v in "FACTORY_CI_WAIT=abc" "FACTORY_CI_WAIT=30m" "FACTORY_CI_WAIT=2.5" "FACTORY_CI_WAIT=-3" "FACTORY_CI_POLL=x"; do
  (cd "$WORK" && env FACTORY_CI_POLL=1 FACTORY_CI_WAIT=2 "$v" bash "$ROOT/skills/work-issue/tools/ci-wait.sh" 9) > "$OUT" 2>&1 &
  pid=$!
  for _ in $(seq 10); do kill -0 "$pid" 2>/dev/null || break; sleep 1; done
  if kill -0 "$pid" 2>/dev/null; then kill "$pid"; fail "ci-wait.sh still running with $v"; fi
  STATUS=0; wait "$pid" || STATUS=$?
  [ "$STATUS" = 3 ] || fail "with $v, expected exit status 3, got $STATUS"
  expect_output "${v%%=*}"
done
# A leading zero is still a whole number, not octal.
STATUS=0
(cd "$WORK" && FACTORY_CI_WAIT=08 FACTORY_CI_POLL=1 bash "$ROOT/skills/work-issue/tools/ci-wait.sh" 9) > "$OUT" 2>&1 \
  || STATUS=$?
expect_status 2
exit 0
