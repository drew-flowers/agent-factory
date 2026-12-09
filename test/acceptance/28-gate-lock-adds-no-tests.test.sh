#!/usr/bin/env bash
# #28: Given an otherwise ready PR whose lock branch acceptance/5 is a commit that adds no acceptance test,
# when the gate runs, then it exits 1 and gives one reason: "- acceptance/5 adds no acceptance tests".
# The PR changes no acceptance test either.
source "$(dirname "$0")/../lib/factory.sh"
fx_repo main on
fx_issue_branch 5
echo "notes for #5" > "$WORK/notes-5.txt"
fx_commit_here "Notes for #5"
fx_lock_ref branch acceptance/5
echo "change for #5" > "$WORK/change-5.txt"
fx_commit_here "Implement #5"
fx_pr_open 5 9
fx_gate 9 --dry-run
expect_one_refusal "- acceptance/5 adds no acceptance tests"
