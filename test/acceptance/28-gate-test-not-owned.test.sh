#!/usr/bin/env bash
# #28: Given an otherwise ready PR that adds an acceptance test after the lock, when the gate runs, then it
# exits 1 and gives one reason: "- changes an acceptance test it doesn't own: test/acceptance/6.test.sh".
source "$(dirname "$0")/../lib/factory.sh"
fx_repo main on
fx_issue_branch 5
fx_write_test 5 'exit 0'
fx_commit_here "Add acceptance tests for #5"
fx_lock_ref branch acceptance/5
fx_write_test 6 'exit 0'
echo "change for #5" > "$WORK/change-5.txt"
fx_commit_here "Implement #5"
fx_pr_open 5 9
fx_gate 9 --dry-run
expect_one_refusal "- changes an acceptance test it doesn't own: test/acceptance/6.test.sh"
