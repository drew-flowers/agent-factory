#!/usr/bin/env bash
# shellcheck disable=SC2034 # expect_status, from the sourced library, reads STATUS.
# #155: Given an issue with an escalation and a later decision from an author with the permission `read` or `none`,
# when `decision.sh <N>` runs, then it exits 1.
# The authors: reader (read), stranger (none: the fake GitHub doesn't know the login), triager (triage, which isn't
# write access either), and a deleted account, whose comment has no user.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/155-lib.sh"
dec_repo
for who in reader stranger triager deleted; do
  fx_state '.comments["5"] = []'
  comment writer 'factory-escalation: which name?'
  if [ "$who" = deleted ]; then
    fx_state '.comments["5"] += [{id: 1999, body: "factory-decision: use the new name.", user: null}]'
  else
    comment "$who" 'factory-decision: use the new name.'
  fi
  run_decision
  [ "$STATUS" = 1 ] || fail "decision.sh exited $STATUS, not 1, for a decision by $who"
done
exit 0
