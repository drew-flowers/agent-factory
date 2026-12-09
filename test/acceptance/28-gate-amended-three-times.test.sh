#!/usr/bin/env bash
# #28: Given an otherwise ready PR whose tests have amendment branches acceptance/5.1, .2 and .3, when the gate
# runs, then it exits 1 and gives one reason: "- acceptance tests amended more than twice: escalate".
# The PR's test equals the latest amendment.
source "$(dirname "$0")/../lib/factory.sh"
fx_repo main on
fx_issue_branch 5
fx_write_test 5 'exit 0 # first lock'
fx_commit_here "Add acceptance tests for #5"
fx_lock_ref branch acceptance/5
fx_amend 5 1 'exit 0 # amendment 1'
fx_amend 5 2 'exit 0 # amendment 2'
fx_amend 5 3 'exit 0 # amendment 3'
echo "change for #5" > "$WORK/change-5.txt"
fx_commit_here "Implement #5"
fx_pr_open 5 9
fx_gate 9 --dry-run
expect_one_refusal "- acceptance tests amended more than twice: escalate"
