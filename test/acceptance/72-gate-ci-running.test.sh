#!/usr/bin/env bash
# #72: Given a check run on the head commit that is queued or in_progress, then the gate refuses with a line that
# contains "CI still running" and names the run.
# Each status on its own, with a passing run beside it. A run still going has no conclusion yet.
source "$(dirname "$0")/../lib/factory.sh"
for st in queued in_progress; do
  ( source "$(dirname "$0")/../lib/factory.sh"
    fx_repo main on
    fx_pr 5 9
    fx_check_runs "$HEAD_SHA" '[{"name": "check", "status": "completed", "conclusion": "success"},
      {"name": "check macos", "status": "'"$st"'", "conclusion": null}]'
    fx_gate 9
    expect_status 1
    expect_line "GATE: NOT READY"
    grep -F "CI still running" "$OUT" | grep -qF "check macos" || fail "no line says CI still running and names 'check macos'"
    state_is '.pulls["9"].merged == false'
  ) || { echo "with the status $st" >&2; exit 1; }
done
exit 0
