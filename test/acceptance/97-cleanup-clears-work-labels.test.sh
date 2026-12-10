#!/usr/bin/env bash
# #97: Given a merged PR from issue-5-x, with factory:review and factory:in-progress on issue 5, when the clean-up
# workflow runs, then issue 5 has neither label. Its other labels stay.
# "Its other labels": risk:low and factory:flagged, set beside the two work labels.
# #97: Given issue 5 with neither factory:review nor factory:in-progress, then the workflow succeeds.
# "Succeeds": the step exits 0 after a merged PR from issue-5-x, and issue 5 keeps its one label, risk:low.
# #97: Given a PR closed without a merge, then the workflow changes no label.
# The PR's branch is issue-5-x, and issue 5 has factory:review and factory:in-progress.
# #154: Given an issue PR that merged, whose issue has factory:needs-human, when the script runs, then the issue no
# longer has that label.
# It merged into milestone-7, with the issue open, and into the default branch main, with the issue already closed,
# as GitHub closes it. The issue's other labels, risk:low and factory:flagged, stay.
# The #97 cases run the template on one saved repo with main and issue-5-x. The #154 cases add milestone-7, as
# 154-lib.sh says.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/154-lib.sh"
fx_repo main on
fx_branch issue-5-x main
fx_save labels

fx_issue 5 closed
fx_state '.issues["5"].labels = [{name: "risk:low"}, {name: "factory:review"}, {name: "factory:in-progress"}, {name: "factory:flagged"}]'
fx_pr_closed_event true issue-5-x
fx_lock_workflow "$CLEANUP_WORKFLOW"
expect_status 0
state_is '[.issues["5"].labels[].name] | all(. != "factory:review")'
state_is '[.issues["5"].labels[].name] | all(. != "factory:in-progress")'
state_is '[.issues["5"].labels[].name] | sort == ["factory:flagged", "risk:low"]'

fx_restore labels
fx_issue 5 closed
fx_state '.issues["5"].labels = [{name: "risk:low"}]'
fx_pr_closed_event true issue-5-x
fx_lock_workflow "$CLEANUP_WORKFLOW"
expect_status 0
state_is '[.issues["5"].labels[].name] == ["risk:low"]'

fx_restore labels
fx_issue 5
fx_state '.issues["5"].labels = [{name: "factory:review"}, {name: "factory:in-progress"}]'
fx_pr_closed_event false issue-5-x
fx_lock_workflow "$CLEANUP_WORKFLOW"
expect_status 0
state_is '[.issues["5"].labels[].name] == ["factory:review", "factory:in-progress"]'

fx_restore labels
# shellcheck disable=SC2034 # cu_keep reads it.
CU_DEFAULT=main
fx_branch milestone-7 main
cu_keep needs-human
for wf in "${CLEANUP_COPIES[@]}"; do
  for case in milestone-7:open main:closed; do
    ( base="${case%%:*}" st="${case#*:}"
      cu_use needs-human
      cu_issue 5 "$st" risk:low factory:needs-human factory:flagged
      cu_run "$wf" true issue-5-x "$base"
      expect_status 0
      state_is '[.issues["5"].labels[].name] | all(. != "factory:needs-human")'
      state_is '[.issues["5"].labels[].name] | sort == ["factory:flagged", "risk:low"]'
    ) || { echo "workflow: $wf, base and state: $case" >&2; exit 1; }
  done
done
exit 0
