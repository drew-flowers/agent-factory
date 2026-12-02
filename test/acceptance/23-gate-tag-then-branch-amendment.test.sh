#!/usr/bin/env bash
# #23: Given a lock tag acceptance/<N>, a lock branch acceptance/<N>.1 with a changed test, and a PR whose tests
# equal acceptance/<N>.1's, when the gate runs, then it prints no "locked test changed" line.
source "$(dirname "$0")/../lib/factory.sh"
fx_repo main on
fx_issue_branch 5
fx_write_test 5 'exit 0 # first lock'
fx_commit_here "Add acceptance tests for #5"
fx_lock_ref tag acceptance/5
fx_write_test 5 'exit 0 # amended'
fx_commit_here "Amend acceptance tests for #5"
fx_lock_ref branch acceptance/5.1
echo "change for #5" > "$WORK/change-5.txt"
fx_commit_here "Implement #5"
fx_pr_open 5 9
fx_gate 9 --dry-run
grep -q 'locked test changed' "$OUT" && fail "the gate didn't judge the tests against acceptance/5.1"
true
