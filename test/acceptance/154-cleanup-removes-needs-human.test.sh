#!/usr/bin/env bash
# #154: Given an issue PR that merged, whose issue has factory:needs-human, when the script runs, then the issue no
# longer has that label.
# It merged into milestone-7, with the issue open, and into the default branch main, with the issue already closed,
# as GitHub closes it. The issue's other labels, risk:low and factory:flagged, stay.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/154-lib.sh"
for wf in "${CLEANUP_COPIES[@]}"; do
  for case in milestone-7:open main:closed; do
    ( source "$(dirname "$0")/../lib/factory.sh"
      base="${case%%:*}" st="${case#*:}"
      cu_repo main
      cu_issue 5 "$st" risk:low factory:needs-human factory:flagged
      cu_run "$wf" true issue-5-x "$base"
      expect_status 0
      state_is '[.issues["5"].labels[].name] | all(. != "factory:needs-human")'
      state_is '[.issues["5"].labels[].name] | sort == ["factory:flagged", "risk:low"]'
    ) || { echo "workflow: $wf, base and state: $case" >&2; exit 1; }
  done
done
exit 0
