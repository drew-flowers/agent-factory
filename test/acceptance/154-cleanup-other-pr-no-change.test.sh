#!/usr/bin/env bash
# #154: Given a PR from a branch whose name doesn't start with issue-, or from a fork, when it merges and the script
# runs, then no issue changes.
# The branches: feature-5, my-issue-5-x, Issue-5-x, ISSUE-5-x, issues-5-x, 5-x and issue_5-x. The forks: issue-5-x
# from other/r, from o/r-fork, and from a deleted fork, whose head repo GitHub sends as null. Each merged into
# milestone-7, which isn't the default branch. Issue 5 is open with factory:needs-human, factory:review and
# factory:in-progress. "No issue changes": the issues on the fake GitHub are the same after the run, and the script
# made no call to an issue that isn't a GET.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/154-lib.sh"
for wf in "${CLEANUP_COPIES[@]}"; do
  for case in feature-5:o/r my-issue-5-x:o/r Issue-5-x:o/r ISSUE-5-x:o/r issues-5-x:o/r 5-x:o/r issue_5-x:o/r \
              issue-5-x:other/r issue-5-x:o/r-fork issue-5-x:null; do
    ( source "$(dirname "$0")/../lib/factory.sh"
      head="${case%%:*}" repo="${case#*:}"
      cu_repo main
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
