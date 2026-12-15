#!/usr/bin/env bash
# #389: The list of escalations in counts.sh's "## Counts" section.
# - Given a milestone whose issues have escalations, when counts.sh <M> runs, then "## Counts" has a line
#   "Escalations: <N>". Below it, one list item for each escalation, in order of issue number, then in the order of
#   the comments. Each item gives the issue, the first line of the escalation without the mark "factory-escalation:",
#   the first line of the decision that answers it without the mark "factory-decision:", and the URLs of both.
# - The decision that answers an escalation is a "factory-decision:" comment on the same issue, after the escalation
#   and before the next escalation, and the newest such comment. With no such decision, the item says "no decision"
#   in place of the decision and its URL.
# - An escalation or a decision whose first line holds only its mark gives the first non-empty line after the mark.
#   A CR at the end of a line isn't part of the quote.
# - Given a milestone with no escalation, the line is "Escalations: 0", and no list item follows it.
# Each case starts from the same repo and fake GitHub, and makes its changes to the fake GitHub in one jq call.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/183-lib.sh"
source "$(dirname "$0")/319-lib.sh"
source "$(dirname "$0")/347-lib.sh"
source "$(dirname "$0")/389-lib.sh"
fx_save repo

# The list. Issue 9 sorts after 12 as text, and before it as a number. Issue 13 is in another milestone.
( state_batch
  m_issue 9 8
  m_issue 12 8
  m_issue 13 9
  m_issue 14 8
  m_comment 9 91 'factory-escalation: Does find.sh exit 1 or 0?
More detail.'
  m_comment 9 92 'factory-decision: Exit 1.
Because a missing file is an error.'
  m_comment 12 120 'factory-decision: An early word.'
  m_comment 12 121 'factory-escalation: Which lock?'
  m_comment 12 122 'factory-decision: The old lock.'
  m_comment 12 123 'factory-decision: The new lock.'
  m_comment 12 124 'A note.
factory-decision: not at the start of the comment.'
  m_comment 12 125 'factory-escalation: Which cache?'
  m_comment 12 126 'A note.
factory-escalation: not at the start either.'
  m_comment 12 127 $'factory-escalation:\r\n\r\nShould the gate run from the trunk?\r\nfactory-considered: none settles it.\r\n'
  m_comment 12 128 $'factory-decision:\n\nFrom the trunk.\r\n'
  m_comment 12 129 'factory-escalation: Is the last one answered?'
  m_comment 13 131 'factory-escalation: Another milestone.'
  m_comment 13 132 'factory-decision: Another answer.'
  state_apply
  run_counts 8
  expect_status 0
  expect_escalations 5
  expect_escalation 1 9 'Does find.sh exit 1 or 0?' "$(m_url 9 91)" 'Exit 1.' "$(m_url 9 92)"
  expect_escalation 2 12 'Which lock?' "$(m_url 12 121)" 'The new lock.' "$(m_url 12 123)"
  expect_escalation 3 12 'Which cache?' "$(m_url 12 125)" 'no decision'
  expect_escalation 4 12 'Should the gate run from the trunk?' "$(m_url 12 127)" 'From the trunk.' "$(m_url 12 128)"
  expect_escalation 5 12 'Is the last one answered?' "$(m_url 12 129)" 'no decision'
  expect_not_in_escalation 2 'The old lock.'
  expect_not_in_escalation 2 "$(m_url 12 122)"
  expect_not_in_escalation 2 'An early word.'
  for w in 'More detail' 'a missing file' 'not at the start' 'Another' 'factory-considered' 'none settles it'; do
    if escalation_items | grep -qF -- "$w"; then fail "a list item holds '$w': $(escalation_items)"; fi
  done
  if grep -q $'\r' "$OUT"; then fail "the output holds a CR"; fi
) || { echo "case: the list" >&2; exit 1; }

# No escalation in the milestone: a decision alone, and an escalation in another milestone.
fx_restore repo
( state_batch
  m_issue 12 8
  m_issue 13 9
  m_comment 12 121 'factory-decision: Keep the cache.'
  m_comment 13 131 'factory-escalation: Another milestone.'
  state_apply
  run_counts 8
  expect_status 0
  expect_escalations 0
) || { echo "case: no escalation" >&2; exit 1; }
exit 0
