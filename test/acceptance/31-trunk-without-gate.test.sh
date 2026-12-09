#!/usr/bin/env bash
# #31: Given a trunk that holds no skills/work-issue/tools/merge-gate.sh, when the gate runs, then it judges
# the PR as before, whatever copy of the gate runs. Here a copy that differs from this checkout's gate runs on
# a ready PR, so it merges.
source "$(dirname "$0")/../lib/factory.sh"
fx_repo main on
fx_pr 5 9
GATE="$(fx_gate_copy changed)"
echo "# a change" >> "$GATE"
echo "# a change" >> "$(dirname "$GATE")/trunk.sh"
fx_gate 9
expect_status 0
expect_line "check: pass"
expect_line "GATE: MERGED into main"
state_is '.pulls["9"].merged == true'
