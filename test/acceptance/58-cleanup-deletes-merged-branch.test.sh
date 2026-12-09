#!/usr/bin/env bash
# #58: Given a merged PR whose head branch issue-5-x is on origin, when the script runs, then origin no longer has
# issue-5-x.
# Other branches stay: the default branch, and another issue's branch issue-50-y.
source "$(dirname "$0")/../lib/factory.sh"
fx_repo main on
fx_branch issue-5-x main
fx_branch issue-50-y main
fx_pr_closed_event true issue-5-x
fx_lock_workflow "$CLEANUP_WORKFLOW"
expect_status 0
fx_has_branch issue-5-x && fail "origin still has issue-5-x"
fx_has_branch issue-50-y || fail "origin lost issue-50-y"
fx_has_branch main || fail "origin lost main"
exit 0
