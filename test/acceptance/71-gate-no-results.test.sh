#!/usr/bin/env bash
# #71: Given a check that exits 0 and writes no results file, or an empty one, then the gate refuses. A line of its
# output contains "the check reported no test results".
# Also when the check removes a file that was there. "Refuses": exit 1, "GATE: NOT READY", and the PR isn't merged.
source "$(dirname "$0")/../lib/factory.sh"
for body in 'exit 0' ': > "$FACTORY_RESULTS"; exit 0' 'rm -f "$FACTORY_RESULTS"; exit 0'; do
  ( source "$(dirname "$0")/../lib/factory.sh"
    fx_repo main on
    fx_check_script main "$body"
    fx_pr 5 9
    fx_gate 9
    expect_status 1
    expect_line "GATE: NOT READY"
    expect_output "the check reported no test results"
    state_is '.pulls["9"].merged == false'
  ) || { echo "with the check: $body" >&2; exit 1; }
done
exit 0
