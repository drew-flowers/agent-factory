#!/usr/bin/env bash
# #153: Given a PR that merged into a milestone branch, whose issue is open with factory:review, when the gate runs
# on it, then the gate removes factory:review and closes the issue. It prints "GATE: ALREADY MERGED" and exits 0.
source "$(dirname "$0")/153-lib.sh"
fx_milestone_pr 3 8 '[{"name": "risk:low"}, {"name": "factory:review"}]'
fx_merged 8
fx_gate 8
expect_status 0
expect_line "GATE: ALREADY MERGED"
state_is '.issues["3"].labels | map(.name) | index("factory:review") | not'
state_is '.issues["3"].state == "closed"'
expect_not_merged_line
