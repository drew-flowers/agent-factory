#!/usr/bin/env bash
# #58: Given branches acceptance/5 and acceptance/5.1 with issue 5 closed, and acceptance/7 with issue 7 open.
# When the script runs for any merged PR, then origin no longer has acceptance/5 or acceptance/5.1. It still has
# acceptance/7.
# "Any merged PR": one from an issue branch, and one from a branch with another name. A lock branch whose issue
# GitHub doesn't know (acceptance/8) stays, and so do names that aren't lock branches (acceptance/5x,
# acceptance/notes).
source "$(dirname "$0")/../lib/factory.sh"
for head in issue-9-x release-notes; do
  ( source "$(dirname "$0")/../lib/factory.sh"
    fx_repo main on
    fx_issue 5 closed
    fx_issue 7 open
    for b in acceptance/5 acceptance/5.1 acceptance/7 acceptance/8 acceptance/5x acceptance/notes "$head"; do
      fx_branch "$b" main
    done
    fx_pr_closed_event true "$head"
    fx_lock_workflow "$CLEANUP_WORKFLOW"
    expect_status 0
    for b in acceptance/5 acceptance/5.1; do fx_has_branch "$b" && fail "origin still has $b"; done
    for b in acceptance/7 acceptance/8 acceptance/5x acceptance/notes; do fx_has_branch "$b" || fail "origin lost $b"; done
  ) || { echo "with a merged PR from $head" >&2; exit 1; }
done
exit 0
