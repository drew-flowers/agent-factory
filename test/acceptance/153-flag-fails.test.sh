#!/usr/bin/env bash
# #153: Given a PR that the gate merges into a milestone branch with flags, when the call that adds factory:flagged
# fails, then the gate exits 1 and its output names that call.
source "$(dirname "$0")/153-lib.sh"
fx_milestone_pr 3 8 '[{"name": "risk:high"}, {"name": "factory:review"}]'
export FAKE_GH_FAIL='^POST .*/issues/3/labels$'
fx_gate 8
expect_status 1
state_is '.pulls["8"].merged == true'
state_is '.issues["3"].labels | map(.name) | index("factory:flagged") | not'
expect_names 'factory:flagged' '#3'
