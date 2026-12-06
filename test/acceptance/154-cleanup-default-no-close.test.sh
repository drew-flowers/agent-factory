#!/usr/bin/env bash
# #154: Given an issue PR that merged into the default branch, when the script runs, then it doesn't call GitHub to
# close issue N.
# "Call GitHub to close": a gh call that changes issue N itself, issues/<N>, with a method other than GET. The
# default is main, then develop, a branch whose name isn't main. The issue is open on the fake GitHub, which doesn't
# close it on a merge, and stays open.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/154-lib.sh"
for wf in "${CLEANUP_COPIES[@]}"; do
  for default in main develop; do
    ( source "$(dirname "$0")/../lib/factory.sh"
      cu_repo "$default"
      cu_issue 5 open factory:review
      cu_run "$wf" true issue-5-x "$default"
      expect_status 0
      calls="$(cu_changes '(^|/)issues/5($|[?])')"
      [ -z "$calls" ] || fail "the script called GitHub to change issue 5 itself: $calls"
      state_is '.issues["5"].state == "open"'
    ) || { echo "workflow: $wf, default: $default" >&2; exit 1; }
  done
done
exit 0
