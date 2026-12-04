#!/usr/bin/env bash
# #50: Given the develop setup, when the gate runs with a merge-gate.sh that differs from develop's copy, then it
# refuses.
# The copy's trunk.sh is develop's. "Refuses": exit 1, "GATE: NOT READY", a line that names develop and
# merge-gate.sh, no write to GitHub, and the PR isn't merged.
source "$(dirname "$0")/../lib/factory.sh"
fx_develop_repo
fx_on develop
mkdir -p "$WORK/skills/work-issue/tools"
cp "$ROOT/skills/work-issue/tools/merge-gate.sh" "$ROOT/skills/work-issue/tools/trunk.sh" "$WORK/skills/work-issue/tools/"
fx_commit develop "Add the gate's scripts"
fx_pr 5 9 develop
GATE="$(fx_gate_copy changed)"
echo "# a change" >> "$GATE"
: > "$FAKE_GH_LOG"
fx_gate 9
expect_status 1
expect_line "GATE: NOT READY"
grep -F "merge-gate.sh" "$OUT" | grep -qw develop || fail "no line names develop and merge-gate.sh"
expect_no_writes
state_is '.pulls["9"].merged == false'
exit 0
