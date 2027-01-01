#!/usr/bin/env bash
# #735: on a trunk that holds no gate, nothing proves the files beside the gate. A gate that went on without one of
# them would run the check with the settings that leave out tests, or skip a rule. So it refuses, names the file and
# writes nothing to GitHub.
source "$(dirname "$0")/../lib/factory.sh"
own=skills/work-issue/tools
fx_repo main on
fx_pr 5 9

GATE="$(fx_gate_copy missing)"
export GATE
rm "$FX/missing/$own/check-settings.sh" || fail "setup: the gate has no check-settings.sh"
: > "$FAKE_GH_LOG"
fx_gate 9
expect_status 1
expect_line "GATE: NOT READY"
expect_line "- can't read $own/check-settings.sh beside this gate"
expect_no_writes
state_is '.pulls["9"].merged == false'
