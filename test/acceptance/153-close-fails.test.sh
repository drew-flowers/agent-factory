#!/usr/bin/env bash
# #153: Given a PR that the gate merges into a milestone branch, when the call that closes the issue fails, then
# the gate exits 1. Its output names that call and doesn't contain "GATE: MERGED".
source "$(dirname "$0")/153-lib.sh"
fx_milestone_pr 3 8 '[{"name": "risk:low"}, {"name": "factory:review"}]'
export FAKE_GH_FAIL='^PATCH .*/issues/3$'
fx_gate 8
expect_status 1
state_is '.pulls["8"].merged == true'
state_is '.issues["3"].state == "open"'
expect_names 'clos' '#3'
expect_not_merged_line
