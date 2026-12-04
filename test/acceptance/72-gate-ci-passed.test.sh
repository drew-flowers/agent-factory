#!/usr/bin/env bash
# #72: Given check runs on the head commit whose conclusions are all success, neutral or skipped, or no check runs
# at all, then the gate passes this rule.
# "Passes this rule": the PR is otherwise ready, so the gate merges it.
source "$(dirname "$0")/../lib/factory.sh"
for runs in '[{"name": "a", "status": "completed", "conclusion": "success"},
              {"name": "b", "status": "completed", "conclusion": "neutral"},
              {"name": "c", "status": "completed", "conclusion": "skipped"}]' '[]' none; do
  ( source "$(dirname "$0")/../lib/factory.sh"
    fx_repo main on
    fx_pr 5 9
    [ "$runs" = none ] || fx_check_runs "$HEAD_SHA" "$runs"
    fx_gate 9
    expect_status 0
    expect_line "GATE: MERGED into main"
    state_is '.pulls["9"].merged == true'
  ) || { echo "with the check runs: $runs" >&2; exit 1; }
done
exit 0
