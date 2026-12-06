#!/usr/bin/env bash
# shellcheck disable=SC2034 # expect_status, from the sourced library, reads STATUS.
# #155: Given an issue with two decisions after its newest escalation, when `decision.sh <N>` runs, then it prints
# the newer decision.
# Both decisions are from authors with write access, as in the first criterion. The variants: the same author or
# two; an older escalation, with a decision of its own, before the newest one; a plain comment after the newer
# decision; the two decisions on different pages of 100 comments. "Prints the newer decision": its body exactly,
# and it exits 0.
here="$(dirname "$0")"
older='factory-decision: use the old name.'
newer=$'factory-decision: no, use the new name.\nSorry for the noise.'
# variant <older's author> <newer's author> <an older escalation: yes or no> <filler between the decisions>
variant() {
  ( source "$here/../lib/factory.sh"
    source "$here/155-lib.sh"
    dec_repo
    if [ "$3" = yes ]; then
      comment writer 'factory-escalation: the first question.'
      comment owner 'factory-decision: the answer to the first question.'
    fi
    comment writer 'factory-escalation: which name?'
    comment "$1" "$older"
    fx_state --argjson n "$4" '.comments["5"] += [range($n) | {id: (5000 + .), body: "note \(.)", user: {login: "writer"}}]'
    comment "$2" "$newer"
    comment writer 'Starting again.'
    run_decision
    expect_status 0
    expect_printed "$newer"
  ) || { echo "with the authors $1 and $2, an older escalation: $3, $4 comments between" >&2; exit 1; }
}
variant owner owner no 0
variant owner writer no 0
variant writer maintainer yes 0
variant owner owner yes 150
exit 0
