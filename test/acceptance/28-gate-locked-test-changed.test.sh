#!/usr/bin/env bash
# #28: Given an otherwise ready PR that changes the test that acceptance/5 locks, when the gate runs, then it
# exits 1 and gives one reason: "- locked test changed: test/acceptance/5.test.sh".
source "$(dirname "$0")/../lib/factory.sh"
fx_repo main on
fx_issue_branch 5
fx_write_test 5 'exit 0 # locked'
fx_commit_here "Add acceptance tests for #5"
fx_lock_ref branch acceptance/5
fx_write_test 5 'exit 0 # weakened'
echo "change for #5" > "$WORK/change-5.txt"
fx_commit_here "Implement #5"
fx_pr_open 5 9
fx_gate 9 --dry-run
expect_one_refusal "- locked test changed: test/acceptance/5.test.sh"
