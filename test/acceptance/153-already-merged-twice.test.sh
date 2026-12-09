#!/usr/bin/env bash
# #153: Given a PR that merged into a milestone branch, whose issue is risk:high and has no factory:flagged label,
# when the gate runs on it twice, then the PR still has one factory-flags: comment.
source "$(dirname "$0")/153-lib.sh"
fx_milestone_pr 3 8 '[{"name": "risk:high"}, {"name": "factory:review"}]'
fx_merged 8
fx_gate 8
expect_status 0
fx_gate 8
expect_status 0
expect_line "GATE: ALREADY MERGED"
state_is '.issues["3"].labels | map(.name) | index("factory:flagged")'
[ "$(flag_comments 8)" = 1 ] || fail "expected one factory-flags: comment, got $(flag_comments 8)"
