#!/usr/bin/env bash
# #28: Given a PR whose test equals the latest amendment, acceptance/5.1, and differs from the first lock,
# acceptance/5, when the gate runs, then it prints no "locked test changed" line.
# The PR is otherwise ready, so the gate exits 0.
source "$(dirname "$0")/../lib/factory.sh"
fx_repo main on
fx_issue_branch 5
fx_write_test 5 'exit 0 # first lock'
fx_commit_here "Add acceptance tests for #5"
fx_lock_ref branch acceptance/5
fx_amend 5 1 'exit 0 # amendment 1'
echo "change for #5" > "$WORK/change-5.txt"
fx_commit_here "Implement #5"
fx_pr_open 5 9
fx_gate 9 --dry-run
grep -F -- "locked test changed" "$OUT" >/dev/null && fail "the gate printed a locked test changed line"
expect_status 0
