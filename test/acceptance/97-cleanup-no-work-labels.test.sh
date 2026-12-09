#!/usr/bin/env bash
# #97: Given issue 5 with neither factory:review nor factory:in-progress, then the workflow succeeds.
# "Succeeds": the step exits 0 after a merged PR from issue-5-x, and issue 5 keeps its one label, risk:low.
source "$(dirname "$0")/../lib/factory.sh"
fx_repo main on
fx_branch issue-5-x main
fx_issue 5 closed
fx_state '.issues["5"].labels = [{name: "risk:low"}]'
fx_pr_closed_event true issue-5-x
fx_lock_workflow "$CLEANUP_WORKFLOW"
expect_status 0
state_is '[.issues["5"].labels[].name] == ["risk:low"]'
exit 0
