#!/usr/bin/env bash
# #23: Given a lock branch and a lock tag acceptance/<N> whose test files differ, and a PR whose tests equal the
# lock branch's, when the gate runs, then it prints no "locked test changed" line.
source "$(dirname "$0")/../lib/factory.sh"
fx_repo main on
fx_issue_branch 5
fx_write_test 5 'exit 0 # tag'
fx_commit_here "Add acceptance tests for #5"
fx_lock_ref tag acceptance/5
fx_write_test 5 'exit 0 # branch'
fx_commit_here "Add acceptance tests for #5 again"
fx_lock_ref branch acceptance/5
echo "change for #5" > "$WORK/change-5.txt"
fx_commit_here "Implement #5"
fx_pr_open 5 9
fx_gate 9 --dry-run
grep -q 'locked test changed' "$OUT" && fail "the gate judged the tests against the tag"
true
