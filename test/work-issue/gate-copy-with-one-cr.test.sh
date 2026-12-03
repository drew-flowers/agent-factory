#!/usr/bin/env bash
# A gate copy that differs from the trunk's only by one carriage return at the end of one line isn't the
# trunk's copy: on Linux a CR can change what a line does. The gate refuses. Only a copy whose every line ends
# in CRLF, as a Windows checkout writes it, counts as the same.
source "$(dirname "$0")/../lib/factory.sh"
fx_repo main on
fx_trunk_holds_gate
fx_pr 5 9
GATE="$(fx_gate_copy changed)"
awk 'NR == 2 { printf "%s\r\n", $0; next } { print }' "$ROOT/skills/work-issue/tools/merge-gate.sh" > "$GATE"
cmp -s "$GATE" "$ROOT/skills/work-issue/tools/merge-gate.sh" && fail "the copy didn't change"
: > "$FAKE_GH_LOG"
fx_gate 9
expect_status 1
expect_line "GATE: NOT READY"
grep -F "merge-gate.sh" "$OUT" | grep -qw main || fail "no line names main and merge-gate.sh"
expect_no_writes
