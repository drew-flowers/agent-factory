#!/usr/bin/env bash
# #97: Given a merged PR from issue-5-x, with factory:review and factory:in-progress on issue 5, when the clean-up
# workflow runs, then issue 5 has neither label. Its other labels stay.
# "Its other labels": risk:low and factory:flagged, set beside the two work labels.
source "$(dirname "$0")/../lib/factory.sh"
fx_repo main on
fx_branch issue-5-x main
fx_issue 5 closed
fx_state '.issues["5"].labels = [{name: "risk:low"}, {name: "factory:review"}, {name: "factory:in-progress"}, {name: "factory:flagged"}]'
fx_pr_closed_event true issue-5-x
fx_lock_workflow "$CLEANUP_WORKFLOW"
expect_status 0
state_is '[.issues["5"].labels[].name] | all(. != "factory:review")'
state_is '[.issues["5"].labels[].name] | all(. != "factory:in-progress")'
state_is '[.issues["5"].labels[].name] | sort == ["factory:flagged", "risk:low"]'
exit 0
