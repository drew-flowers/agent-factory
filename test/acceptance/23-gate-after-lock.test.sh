#!/usr/bin/env bash
# #23: Given lock-tests.sh locked an issue's tests, when the gate judges its PR, then no output line starts with
# "- no acceptance tests locked".
# Origin refuses tags, as in a cloud session, so the lock must be one that origin accepts.
source "$(dirname "$0")/../lib/factory.sh"
fx_repo main on
fx_reject_tags
fx_issue_branch 5
fx_write_test 5 'exit 0'
fx_lock
expect_status 0
echo "change for #5" > "$WORK/change-5.txt"
fx_commit_here "Implement #5"
fx_pr_open 5 9
fx_gate 9 --dry-run
grep -q '^- no acceptance tests locked' "$OUT" && fail "the gate didn't find the lock"
true
