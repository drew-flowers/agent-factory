#!/usr/bin/env bash
# #72: Given a check run on the PR's head commit with the conclusion failure, cancelled, timed_out or
# action_required, then the gate refuses. A line of its output names the run and its conclusion.
# Each conclusion on its own, with a passing run beside it. "Refuses": exit 1, "GATE: NOT READY", and the PR
# isn't merged. The run's name has a space in it.
source "$(dirname "$0")/../lib/factory.sh"
for c in failure cancelled timed_out action_required; do
  ( source "$(dirname "$0")/../lib/factory.sh"
    fx_repo main on
    fx_pr 5 9
    fx_check_runs "$HEAD_SHA" '[{"name": "check", "status": "completed", "conclusion": "success"},
      {"name": "check macos", "status": "completed", "conclusion": "'"$c"'"}]'
    fx_gate 9
    expect_status 1
    expect_line "GATE: NOT READY"
    grep -F "check macos" "$OUT" | grep -qF "$c" || fail "no line names the run 'check macos' and $c"
    state_is '.pulls["9"].merged == false'
  ) || { echo "with the conclusion $c" >&2; exit 1; }
done
exit 0
