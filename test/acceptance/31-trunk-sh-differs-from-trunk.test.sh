#!/usr/bin/env bash
# #31: Given a trunk that holds skills/work-issue/tools/merge-gate.sh, when someone runs a gate whose trunk.sh
# differs from the trunk's copy, then the gate exits 1. It prints "GATE: NOT READY" and a line that contains
# the trunk's name, main, and trunk.sh. It makes no write to GitHub.
# The copy's merge-gate.sh is the same as the trunk's. The PR is otherwise ready and AUTO_MERGE is on.
source "$(dirname "$0")/../lib/factory.sh"
fx_repo main on
fx_trunk_holds_gate
fx_pr 5 9
GATE="$(fx_gate_copy changed)"
echo "# a change" >> "$(dirname "$GATE")/trunk.sh"
: > "$FAKE_GH_LOG"
fx_gate 9
expect_status 1
expect_line "GATE: NOT READY"
grep -F "trunk.sh" "$OUT" | grep -qw main || fail "no line names main and trunk.sh"
expect_no_writes
state_is '.pulls["9"].merged == false'
