#!/usr/bin/env bash
# #154: Given an issue PR that merged into a branch that isn't the default branch, when the clean-up workflow's
# script runs, then issue N is closed, with the reason "completed".
# The branches it merged into, with main the default: milestone-7, develop, master, mainline and main-old, which
# start with the default's name. With develop the default, main. The issue was open, with factory:review. Issue
# 154's branch issue-154-fix-the-thing closes issue 154, and not issue 15.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/154-lib.sh"
for wf in "${CLEANUP_COPIES[@]}"; do
  for case in main:milestone-7 main:develop main:master main:mainline main:main-old develop:main; do
    ( source "$(dirname "$0")/../lib/factory.sh"
      default="${case%%:*}" base="${case#*:}"
      cu_repo "$default"
      cu_issue 5 open factory:review
      cu_run "$wf" true issue-5-x "$base"
      expect_status 0
      state_is '.issues["5"].state == "closed"'
      state_is '.issues["5"].state_reason == "completed"'
    ) || { echo "workflow: $wf, default and base: $case" >&2; exit 1; }
  done
  ( source "$(dirname "$0")/../lib/factory.sh"
    cu_repo main
    cu_issue 154 open factory:review
    cu_issue 15 open factory:review
    cu_run "$wf" true issue-154-fix-the-thing milestone-7
    expect_status 0
    state_is '.issues["154"].state == "closed" and .issues["154"].state_reason == "completed"'
    state_is '.issues["15"].state == "open"'
  ) || { echo "workflow: $wf, issue 154" >&2; exit 1; }
done
exit 0
