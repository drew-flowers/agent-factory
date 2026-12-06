#!/usr/bin/env bash
# shellcheck disable=SC2034 # expect_status, from the sourced library, reads STATUS.
# #179: Given a decision whose body ends with line breaks, when `decision.sh <N>` runs, then it prints the body with
# all of them.
# The bodies end with one LF, three LFs, a tab between two LFs and one more, and a line of spaces after an LF.
# "Prints the body": exactly, or with one newline after it, as the #155 tests read it.
here="$(dirname "$0")"
for body in $'factory-decision: keep it.\n' $'factory-decision: keep it.\n\n\n' \
  $'factory-decision: keep it.\n\t\n\n' $'factory-decision: keep it.\n  '; do
  ( source "$here/../lib/factory.sh"
    source "$here/155-lib.sh"
    dec_repo
    comment writer 'factory-escalation: which name?'
    comment owner "$body"
    run_decision
    expect_status 0
    expect_printed "$body"
  ) || { echo "with the body: $(printf '%q' "$body")" >&2; exit 1; }
done
exit 0
