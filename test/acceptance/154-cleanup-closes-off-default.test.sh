#!/usr/bin/env bash
# #154: Given an issue PR that merged into a branch that isn't the default branch, when the clean-up workflow's
# script runs, then issue N is closed, with the reason "completed".
# The branches it merged into, with main the default: milestone-7, develop, master, mainline and main-old, which
# start with the default's name. With develop the default, main. The issue was open, with factory:review. Issue
# 154's branch issue-154-fix-the-thing closes issue 154, and not issue 15.
# #154: Given an issue PR that merged into the default branch, when the script runs, then it doesn't call GitHub to
# close issue N.
# "Call GitHub to close": a gh call that changes issue N itself, issues/<N>, with a method other than GET. The
# default is main, then develop, a branch whose name isn't main. The issue is open on the fake GitHub, which doesn't
# close it on a merge, and stays open.
# #154: Given a PR from a branch whose name doesn't start with issue-, or from a fork, when it merges and the script
# runs, then no issue changes.
# The branches: feature-5, my-issue-5-x, Issue-5-x, ISSUE-5-x, issues-5-x, 5-x and issue_5-x. The forks: issue-5-x
# from other/r, from o/r-fork, and from a deleted fork, whose head repo GitHub sends as null. Each merged into
# milestone-7, which isn't the default branch. Issue 5 is open with factory:needs-human, factory:review and
# factory:in-progress. "No issue changes": the issues on the fake GitHub are the same after the run, and the script
# made no call to an issue that isn't a GET.
# Each case runs on the saved repo whose default branch is main, or the one whose default branch is develop.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/154-lib.sh"
cu_repo main
cu_keep main
cu_fresh
cu_repo develop
cu_keep develop

for wf in "${CLEANUP_COPIES[@]}"; do
  for case in main:milestone-7 main:develop main:master main:mainline main:main-old develop:main; do
    ( default="${case%%:*}" base="${case#*:}"
      cu_use "$default"
      cu_issue 5 open factory:review
      cu_run "$wf" true issue-5-x "$base"
      expect_status 0
      state_is '.issues["5"].state == "closed"'
      state_is '.issues["5"].state_reason == "completed"'
    ) || { echo "workflow: $wf, default and base: $case" >&2; exit 1; }
  done
  ( cu_use main
    cu_issue 154 open factory:review
    cu_issue 15 open factory:review
    cu_run "$wf" true issue-154-fix-the-thing milestone-7
    expect_status 0
    state_is '.issues["154"].state == "closed" and .issues["154"].state_reason == "completed"'
    state_is '.issues["15"].state == "open"'
  ) || { echo "workflow: $wf, issue 154" >&2; exit 1; }

  for default in main develop; do
    ( cu_use "$default"
      cu_issue 5 open factory:review
      cu_run "$wf" true issue-5-x "$default"
      expect_status 0
      calls="$(cu_changes '(^|/)issues/5($|[?])')"
      [ -z "$calls" ] || fail "the script called GitHub to change issue 5 itself: $calls"
      state_is '.issues["5"].state == "open"'
    ) || { echo "workflow: $wf, merged into the default: $default" >&2; exit 1; }
  done

  for case in feature-5:o/r my-issue-5-x:o/r Issue-5-x:o/r ISSUE-5-x:o/r issues-5-x:o/r 5-x:o/r issue_5-x:o/r \
              issue-5-x:other/r issue-5-x:o/r-fork issue-5-x:null; do
    ( head="${case%%:*}" repo="${case#*:}"
      cu_use main
      cu_issue 5 open factory:needs-human factory:review factory:in-progress
      before="$(jq -S .issues "$FAKE_GH_STATE")"
      cu_run "$wf" true "$head" milestone-7 "$repo"
      expect_status 0
      [ "$(jq -S .issues "$FAKE_GH_STATE")" = "$before" ] || fail "an issue changed"
      calls="$(cu_changes '(^|/)issues($|[/?])')"
      [ -z "$calls" ] || fail "the script called GitHub to change an issue: $calls"
    ) || { echo "workflow: $wf, head branch and repo: $case" >&2; exit 1; }
  done
done
exit 0
