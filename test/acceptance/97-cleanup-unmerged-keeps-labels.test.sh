#!/usr/bin/env bash
# #97: Given a PR closed without a merge, then the workflow changes no label.
# The PR's branch is issue-5-x, and issue 5 has factory:review and factory:in-progress.
source "$(dirname "$0")/../lib/factory.sh"
fx_repo main on
fx_branch issue-5-x main
fx_issue 5
fx_state '.issues["5"].labels = [{name: "factory:review"}, {name: "factory:in-progress"}]'
fx_pr_closed_event false issue-5-x
fx_lock_workflow "$CLEANUP_WORKFLOW"
expect_status 0
state_is '[.issues["5"].labels[].name] == ["factory:review", "factory:in-progress"]'
exit 0
