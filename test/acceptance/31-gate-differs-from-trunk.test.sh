#!/usr/bin/env bash
# #31: Given a trunk that holds skills/work-issue/tools/merge-gate.sh, when someone runs a merge-gate.sh whose
# content differs from the trunk's copy, then the gate exits 1. It prints "GATE: NOT READY" and a line that
# contains the trunk's name, main, and skills/work-issue/tools/merge-gate.sh. It makes no write to GitHub.
# The PR is otherwise ready and AUTO_MERGE is on, so a gate that didn't refuse would merge it.
source "$(dirname "$0")/../lib/factory.sh"
fx_repo main on
fx_trunk_holds_gate
fx_pr 5 9
GATE="$(fx_gate_copy changed)"
echo "# a change" >> "$GATE"
: > "$FAKE_GH_LOG"
fx_gate 9
expect_status 1
expect_line "GATE: NOT READY"
grep -F "skills/work-issue/tools/merge-gate.sh" "$OUT" | grep -qw main \
  || fail "no line names main and skills/work-issue/tools/merge-gate.sh"
expect_no_writes
state_is '.pulls["9"].merged == false'
