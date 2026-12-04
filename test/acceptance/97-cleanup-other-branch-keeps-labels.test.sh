#!/usr/bin/env bash
# #97: Given a merged PR from a branch that isn't issue-<N>-..., then the workflow changes no label.
# The branches: feature-5, issue-5 (no dash after the number), issue-x-5, and my-issue-5-x. Issue 5 has
# factory:review and factory:in-progress.
source "$(dirname "$0")/../lib/factory.sh"
fx_repo main on
fx_issue 5
for b in feature-5 issue-5 issue-x-5 my-issue-5-x; do
  fx_branch "$b" main
  fx_state '.issues["5"].labels = [{name: "factory:review"}, {name: "factory:in-progress"}]'
  fx_pr_closed_event true "$b"
  fx_lock_workflow "$CLEANUP_WORKFLOW"
  expect_status 0
  state_is '[.issues["5"].labels[].name] == ["factory:review", "factory:in-progress"]'
done
exit 0
