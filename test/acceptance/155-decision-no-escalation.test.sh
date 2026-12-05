#!/usr/bin/env bash
# shellcheck disable=SC2034 # expect_status, from the sourced library, reads STATUS.
# #155: Given an issue with no escalation, when `decision.sh <N>` runs, then it exits 1.
# The variants: no comments; plain comments; a decision from the owner, with write access, and no escalation before
# it; and comments that hold the escalation mark but don't start with it (white space, a quote, another case, text
# before it, the mark further down), each followed by a decision from the owner.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/155-lib.sh"
dec_repo
# check <what>: decision.sh exits 1.
check() {
  run_decision
  [ "$STATUS" = 1 ] || fail "decision.sh exited $STATUS, not 1, for an issue with $1"
}
check "no comments"
comment writer 'The builder starts.'
comment reader 'A question from a reader.'
check "plain comments"
comment owner 'factory-decision: use the new name.'
check "a decision and no escalation"
for b in ' factory-escalation: stuck.' '> factory-escalation: stuck.' 'Factory-escalation: stuck.' \
  'I am stuck. factory-escalation: stuck.' $'Stuck.\nfactory-escalation: stuck.' 'factory-escalation stuck.'; do
  fx_state '.comments["5"] = []'
  comment writer "$b"
  comment owner 'factory-decision: use the new name.'
  check "the comment $(printf '%q' "$b") and then a decision"
done
exit 0
