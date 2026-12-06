#!/usr/bin/env bash
# shellcheck disable=SC2034 # expect_status, from the sourced library, reads STATUS.
# #155: Given an issue whose only decision is older than its newest escalation, when `decision.sh <N>` runs, then
# it prints nothing and exits 1.
# The decision is from the owner, with write access. The variants: the decision comes before the issue's only
# escalation; it answers an older escalation, and a new escalation follows it; the new escalation is on a later
# page of 100 comments than the decision.
here="$(dirname "$0")"
# variant <an escalation before the decision: yes or no> <filler between the decision and the newest escalation>
variant() {
  ( source "$here/../lib/factory.sh"
    source "$here/155-lib.sh"
    dec_repo
    [ "$1" = no ] || comment writer 'factory-escalation: the first question.'
    comment owner 'factory-decision: the answer.'
    fx_state --argjson n "$2" '.comments["5"] += [range($n) | {id: (5000 + .), body: "note \(.)", user: {login: "writer"}}]'
    comment writer 'factory-escalation: the answer did not decide it. Which one?'
    run_decision
    expect_status 1
    expect_nothing
  ) || { echo "with an escalation before the decision: $1, $2 comments after it" >&2; exit 1; }
}
variant no 0
variant yes 0
variant yes 150
exit 0
