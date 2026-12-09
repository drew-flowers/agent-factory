#!/usr/bin/env bash
# #153: Given a PR that the gate merges, when the issue has no factory:review label, then the gate exits 0.
# One case into a milestone branch, with a flag, and one into the trunk.
source "$(dirname "$0")/153-lib.sh"
( source "$(dirname "$0")/153-lib.sh"
  fx_milestone_pr 3 8 '[{"name": "risk:high"}]'
  fx_gate 8
  expect_status 0
  expect_line "GATE: MERGED into milestone-5"
  state_is '.pulls["8"].merged == true'
  state_is '.issues["3"].state == "closed"'
  state_is '.issues["3"].labels | map(.name) | index("factory:flagged")'
) || fail "milestone case"
( source "$(dirname "$0")/153-lib.sh"
  fx_repo main on
  fx_pr 3 8
  fx_state '.issues["3"].labels = [{name: "risk:low"}]'
  fx_gate 8
  expect_status 0
  expect_line "GATE: MERGED into main"
  state_is '.pulls["8"].merged == true'
) || fail "trunk case"
