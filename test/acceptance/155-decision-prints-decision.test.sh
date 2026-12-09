#!/usr/bin/env bash
# shellcheck disable=SC2034 # expect_status, from the sourced library, reads STATUS.
# #155: Given an issue with an escalation, then a later decision from an author with write access, when
# `decision.sh <N>` runs, then it prints the decision's body and exits 0.
# "Write access": each of write, maintain and admin. "The decision's body": all of it, byte for byte, with the mark,
# its line breaks, white space, quotes, backslashes, $ and non-ASCII text, and a line that starts with
# "factory-escalation:" inside it. The issue has more comments than one page of 100 holds, before the escalation
# and between it and the decision.
here="$(dirname "$0")"
body=$'factory-decision: build it with a flag.\n\n  Keep `--old` working; don\'t "break" it.\n\tA tab, a \\ and $HOME stay.\nfactory-escalation: this line is quoted, not an escalation.\nCaf\xc3\xa9 \xe2\x9c\x93   '
# variant <author> <filler before the escalation> <filler between it and the decision>
variant() {
  ( source "$here/../lib/factory.sh"
    source "$here/155-lib.sh"
    dec_repo
    comment writer "The builder starts."
    fx_state --argjson n "$2" '.comments["5"] += [range($n) | {id: (2000 + .), body: "note \(.)", user: {login: "writer"}}]'
    comment writer $'factory-escalation: the criteria contradict each other.\nWhich one wins?'
    fx_state --argjson n "$3" '.comments["5"] += [range($n) | {id: (5000 + .), body: "later \(.)", user: {login: "reader"}}]'
    comment "$1" "$body"
    run_decision
    expect_status 0
    expect_printed "$body"
  ) || { echo "with the author $1, $2 comments before the escalation and $3 after it" >&2; exit 1; }
}
for who in owner maintainer writer; do variant "$who" 0 0; done
variant owner 150 0
variant writer 0 150
variant maintainer 120 230
exit 0
