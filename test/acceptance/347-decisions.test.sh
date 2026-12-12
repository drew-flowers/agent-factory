#!/usr/bin/env bash
# #347: The decisions that no principle covers, in counts.sh's "## Counts" section, and the queue issue for them.
# - Given a milestone with issues that have comments which start with "factory-decision:" and name no principle,
#   when counts.sh <M> runs, then "## Counts" has a line "Decisions that no principle covers: <N>". Below it, one
#   list item for each such decision, with the issue's number, the decision's first line and its comment's URL. The
#   items are in order of issue number, lowest first, then in the order of the comments.
# - A decision that names a principle as a whole word isn't in the list, nor is a decision on an issue of another
#   milestone. A "factory-considered:" line in a decision doesn't make it name a principle.
# - Given a milestone with no such decision, the line says 0 and no list follows.
# - Given at least one such decision, counts.sh --file <M> creates one queue issue, labelled factory:needs-refinement,
#   whose title names the milestone. Its body quotes each decision with its URL, has the line "factory-source: run",
#   and its last line is "factory-counts: decisions milestone <M>".
# - Given an issue, open or closed, whose body's last line is that line, counts.sh --file <M> creates no second
#   issue. Given no such decision, it creates no issue.
# Each case starts from the same repo and fake GitHub, and makes its changes to the fake GitHub in one jq call.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/183-lib.sh"
source "$(dirname "$0")/220-lib.sh"
source "$(dirname "$0")/319-lib.sh"
source "$(dirname "$0")/347-lib.sh"
fx_save repo

# The list. Issue 9 sorts after 12 and 13 as text, and before them as a number.
( state_batch
  m_issue 9 8
  m_issue 12 8
  m_issue 13 8
  m_issue 14 8
  m_issue 17 9
  m_comment 9 91 'factory-decision: Keep the cache.
It saves a call to GitHub.'
  m_comment 9 92 'A note.
factory-decision: not at the start of the comment.'
  m_comment 12 121 'factory-decision: Run the gate from the trunk.'
  m_comment 12 122 'factory-decision: Fix it in the parser, as fix-root-causes says.'
  m_comment 12 123 $'factory-decision: Write the test first.\r\nThen the code.\r\n'
  m_comment 13 131 "factory-decision: Use one lock.
factory-considered: fix-root-causes doesn't settle it."
  m_comment 13 132 'factory-decision: This is not refix-root-causes.'
  m_comment 14 141 'factory-decision: Split the type.
That is model-the-domain.'
  m_comment 17 171 'factory-decision: Another milestone.'
  state_apply
  run_counts 8
  expect_status 0
  expect_decisions 5
  [ "$(decision_items | grep -c .)" = 5 ] || fail "expected 5 list items, got: $(decision_items)"
  expect_item 1 9 'Keep the cache.' "$(m_url 9 91)"
  expect_item 2 12 'Run the gate from the trunk.' "$(m_url 12 121)"
  expect_item 3 12 'Write the test first.' "$(m_url 12 123)"
  expect_item 4 13 'Use one lock.' "$(m_url 13 131)"
  expect_item 5 13 'This is not refix-root-causes.' "$(m_url 13 132)"
  for w in 'It saves a call' 'Then the code' 'factory-considered' 'not at the start' 'Another milestone' \
    'Split the type' 'as fix-root-causes says'; do
    if decision_items | grep -qF -- "$w"; then fail "a list item holds '$w': $(decision_items)"; fi
  done
  if grep -q $'\r' "$OUT"; then fail "the output holds a CR"; fi
) || { echo "case: the list" >&2; exit 1; }

# No such decision.
fx_restore repo
( state_batch
  m_issue 12 8
  m_issue 13 8
  m_issue 17 9
  m_comment 12 121 'factory-decision: Fix it in the parser, as fix-root-causes says.'
  m_comment 13 131 "factory-escalation: The criteria leave the cache open.
factory-considered: fix-root-causes doesn't settle it."
  m_comment 17 171 'factory-decision: Another milestone.'
  state_apply
  run_counts --file 8
  expect_status 0
  expect_decisions 0
  [ -z "$(decision_items)" ] || fail "a list follows the line with 0: $(decision_items)"
  [ "$(posts_to_issues)" = 0 ] || fail "no decision, but the script created $(posts_to_issues) issues"
) || { echo "case: no decision" >&2; exit 1; }

# The queue issue. Issue 5 marks the decisions of milestone 9, and issue 6 a cause of milestone 8: neither is the
# queue issue for the decisions of milestone 8.
fx_restore repo
( state_batch
  m_issue 5 null
  m_body 5 'Decisions of milestone 9.

factory-source: run
factory-counts: decisions milestone 9'
  m_issue 6 null
  m_body 6 'The cause test.

factory-source: run
factory-counts: test milestone 8'
  m_issue 12 8
  m_issue 13 8
  m_issue 17 9
  m_comment 12 121 'factory-decision: Keep the cache.
It saves a call to GitHub.'
  m_comment 13 131 'factory-decision: Use one lock.'
  m_comment 17 171 'factory-decision: Another milestone.'
  state_apply
  run_counts --file 8
  expect_status 0
  [ "$(posts_to_issues)" = 1 ] || fail "expected one new issue, got $(posts_to_issues)"
  new="$(decisions_issues 8)"
  [ "$(grep -c . <<<"$new")" = 1 ] || fail "expected one issue whose last line marks milestone 8, got: $new"
  jq -e '[.labels[].name] | index("factory:needs-refinement")' <<<"$new" >/dev/null \
    || fail "the new issue isn't labelled factory:needs-refinement: $new"
  title="$(jq -r .title <<<"$new")"
  grep -qE '(^|[^0-9])8([^0-9]|$)' <<<"$title" || fail "the title doesn't name milestone 8: $title"
  body="$(jq -r .body <<<"$new")"
  for w in 'factory-decision: Keep the cache.' 'It saves a call to GitHub.' 'factory-decision: Use one lock.' \
    "$(m_url 12 121)" "$(m_url 13 131)"; do
    grep -qF -- "$w" <<<"$body" || fail "the body doesn't hold '$w': $body"
  done
  if grep -qF 'Another milestone' <<<"$body"; then fail "the body quotes a decision of milestone 9: $body"; fi
  n="$(grep -cx 'factory-source: run' <<<"$body")"
  [ "$n" = 1 ] || fail "the body has $n lines 'factory-source: run', not 1: $body"
) || { echo "case: the queue issue" >&2; exit 1; }

# No second issue, while the first is open or after it is closed.
fx_restore repo
( state_batch
  m_issue 12 8
  m_comment 12 121 'factory-decision: Keep the cache.'
  state_apply
  run_counts --file 8
  expect_status 0
  [ "$(posts_to_issues)" = 1 ] || fail "the first run should create one issue, not $(posts_to_issues)"
  run_counts --file 8
  expect_status 0
  [ "$(posts_to_issues)" = 1 ] || fail "a second run created another issue while the first is open"
  fx_state '.issues |= with_entries(if .value.number > 12 then .value.state = "closed"
    | .value.state_reason = "completed" else . end)'
  run_counts --file 8
  expect_status 0
  [ "$(posts_to_issues)" = 1 ] || fail "a run created another issue after the first was closed"
) || { echo "case: once" >&2; exit 1; }
exit 0
