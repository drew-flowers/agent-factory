#!/usr/bin/env bash
# #23: Given amendments .1 and .2, where .1 exists as both a branch and a tag, when the gate runs, then it
# doesn't print "amended more than twice".
source "$(dirname "$0")/../lib/factory.sh"
fx_repo main on
fx_issue_branch 5
fx_write_test 5 'exit 0 # first lock'
fx_commit_here "Add acceptance tests for #5"
fx_lock_ref branch acceptance/5
fx_write_test 5 'exit 0 # amendment 1'
fx_commit_here "Amend acceptance tests for #5"
fx_lock_ref tag acceptance/5.1
fx_lock_ref branch acceptance/5.1
fx_write_test 5 'exit 0 # amendment 2'
fx_commit_here "Amend acceptance tests for #5 again"
fx_lock_ref branch acceptance/5.2
echo "change for #5" > "$WORK/change-5.txt"
fx_commit_here "Implement #5"
fx_pr_open 5 9
fx_gate 9 --dry-run
grep -q 'amended more than twice' "$OUT" && fail "the gate counted acceptance/5.1 twice"
true
