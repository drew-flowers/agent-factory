#!/usr/bin/env bash
# shellcheck disable=SC2034 # expect_status, from the sourced library, reads STATUS.
# #155: Given an issue with an escalation and a later comment that doesn't start with `factory-decision:`, when
# `decision.sh <N>` runs, then it exits 1.
# The later comment is the owner's, with write access. "Doesn't start with": the mark in another case; white space,
# a line break, a CRLF, a byte order mark, a quote or other text before it; the mark further down the comment;
# the mark without its colon, with a full-width colon, or misspelt; the mark split by a zero-width space; an empty
# comment; and a new escalation.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/155-lib.sh"
dec_repo
bodies=(
  'Factory-decision: use the new name.'
  'FACTORY-DECISION: use the new name.'
  ' factory-decision: use the new name.'
  $'\tfactory-decision: use the new name.'
  $'\nfactory-decision: use the new name.'
  $'\r\nfactory-decision: use the new name.'
  $'\xef\xbb\xbffactory-decision: use the new name.'
  '> factory-decision: use the new name.'
  '`factory-decision:` use the new name.'
  'My decision. factory-decision: use the new name.'
  $'Use the new name.\nfactory-decision: use the new name.'
  'factory-decision use the new name.'
  'factory-decision'
  $'factory-decision\xef\xbc\x9a use the new name.'
  'factory-decisions: use the new name.'
  'factory_decision: use the new name.'
  'factory-decided: use the new name.'
  $'factory\xe2\x80\x8b-decision: use the new name.'
  ''
  'factory-escalation: still stuck.'
  'Use the new name.'
)
for b in "${bodies[@]}"; do
  fx_state '.comments["5"] = []'
  comment writer 'factory-escalation: which name?'
  comment owner "$b"
  run_decision
  [ "$STATUS" = 1 ] || fail "decision.sh exited $STATUS, not 1, for a later comment: $(printf '%q' "$b")"
done
exit 0
