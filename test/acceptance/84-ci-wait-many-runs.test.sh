#!/usr/bin/env bash
# shellcheck disable=SC2034 # expect_status, from the sourced library, reads STATUS.
# #84: Given more than 100 check runs on the head, with a failed one after the first 100, then it exits 1.
# 150 runs: the first 120 pass, and run 121 failed. The line names it.
source "$(dirname "$0")/../lib/factory.sh"
fx_repo main on
fx_pr 5 9
fx_check_runs "$HEAD_SHA" "$(jq -n '[range(150) | {name: "run \(. + 1)", status: "completed",
  conclusion: (if . == 120 then "failure" else "success" end)}]')"
STATUS=0
(cd "$WORK" && FACTORY_CI_POLL=1 FACTORY_CI_WAIT=5 bash "$ROOT/skills/work-issue/tools/ci-wait.sh" 9) > "$OUT" 2>&1 \
  || STATUS=$?
expect_status 1
grep -qw "run 121" "$OUT" || fail "no line names run 121"
exit 0
