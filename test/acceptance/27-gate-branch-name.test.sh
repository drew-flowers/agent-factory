#!/usr/bin/env bash
# #27: Given an otherwise ready PR from a branch not named issue-<N>-..., when the gate runs, then it exits 1
# and gives one reason: "- branch isn't named issue-<N>-...".
source "$(dirname "$0")/../lib/factory.sh"
fx_repo main on
BRANCH="change-for-5"
g fetch -q origin
g switch -q -c "$BRANCH" origin/main
fx_write_test 5 'exit 0'
fx_commit_here "Add acceptance tests for #5"
g tag acceptance/5
g push -q origin refs/tags/acceptance/5
echo "change for #5" > "$WORK/change-5.txt"
fx_commit_here "Implement #5"
fx_pr_open 5 9
fx_gate 9 --dry-run
expect_one_refusal "- branch isn't named issue-<N>-..."
