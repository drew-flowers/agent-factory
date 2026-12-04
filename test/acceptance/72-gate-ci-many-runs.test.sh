#!/usr/bin/env bash
# #72: Given more than 100 check runs on the head commit, with a failed one after the first 100, then the gate
# refuses.
# 150 runs: the first 120 pass, and run 121 failed. The line names it.
source "$(dirname "$0")/../lib/factory.sh"
fx_repo main on
fx_pr 5 9
fx_check_runs "$HEAD_SHA" "$(jq -n '[range(150) | {name: "run \(. + 1)", status: "completed",
  conclusion: (if . == 120 then "failure" else "success" end)}]')"
fx_gate 9
expect_status 1
expect_line "GATE: NOT READY"
grep -qw "run 121" "$OUT" || fail "no line names run 121"
state_is '.pulls["9"].merged == false'
exit 0
