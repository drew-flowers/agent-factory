#!/usr/bin/env bash
# #389: The escalation that each decision that no principle covers answers, and the queue issue of those decisions.
# - Each item of the list "Decisions that no principle covers" also gives the first line of the escalation that the
#   decision answers: the newest escalation before the decision on the same issue. Each quote of a decision in the
#   queue issue of that list gives the same line. A decision with no escalation before it gives "no escalation".
# - The queue issue of decisions that name no principle says that a principle or a rule needs two decisions of one
#   kind, and a fix for tooling needs one.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/183-lib.sh"
source "$(dirname "$0")/319-lib.sh"
source "$(dirname "$0")/347-lib.sh"
source "$(dirname "$0")/389-lib.sh"

# Issue 9 sorts after 12 as text, and before it as a number. Issue 17 is in another milestone. The decision 124 names
# a principle, so it isn't in the list.
state_batch
m_issue 9 8
m_issue 12 8
m_issue 17 9
m_comment 9 90 'factory-decision: Keep the cache.'
m_comment 12 121 'factory-escalation: Which lock?'
m_comment 12 122 'factory-escalation: Which cache?
The criteria leave it open.'
m_comment 12 123 'factory-decision: The small cache.'
m_comment 12 124 'factory-decision: Also the lock, as fix-root-causes says.'
m_comment 12 125 'factory-decision: One lock.'
m_comment 12 126 'factory-escalation: Is the trunk first?'
m_comment 12 127 'factory-decision: Yes, the trunk.'
m_comment 17 171 'factory-escalation: Another milestone.'
m_comment 17 172 'factory-decision: Another answer.'
state_apply
run_counts --file 8
expect_status 0

# The list in "## Counts".
expect_decisions 4
expect_item 1 9 'Keep the cache.' "$(m_url 9 90)"
expect_answers 1 'no escalation'
expect_item 2 12 'The small cache.' "$(m_url 12 123)"
expect_answers 2 'Which cache?'
expect_item 3 12 'One lock.' "$(m_url 12 125)"
expect_answers 3 'Which cache?'
expect_item 4 12 'Yes, the trunk.' "$(m_url 12 127)"
expect_answers 4 'Is the trunk first?'
for w in 'Which lock?' 'The criteria leave it open' 'Another milestone'; do
  if decision_items | grep -qF -- "$w"; then fail "a decision item holds '$w': $(decision_items)"; fi
done
if decision_items | sed -n 4p | grep -qF 'Which cache?'; then fail "decision item 4 quotes an older escalation"; fi

# The queue issue.
[ "$(posts_to_issues)" = 1 ] || fail "expected one new issue, got $(posts_to_issues)"
body="$(decisions_issues 8 | jq -r .body)"
expect_quote_answers "$body" '' 'no escalation' "$(m_url 12 123)"
expect_quote_answers "$body" "$(m_url 9 90)" 'Which cache?' "$(m_url 12 125)"
expect_quote_answers "$body" "$(m_url 12 123)" 'Which cache?' "$(m_url 12 127)"
expect_quote_answers "$body" "$(m_url 12 125)" 'Is the trunk first?' ''
for w in 'Which lock?' 'The criteria leave it open' 'Another milestone'; do
  if grep -qF -- "$w" <<<"$body"; then fail "the queue issue holds '$w': $body"; fi
done

# What a kind of decision needs. "one kind" doesn't say how many decisions a fix for tooling needs.
source "$(dirname "$0")/155-lib.sh"
text="$(tr '[:upper:]' '[:lower:]' <<<"$body")"
text="${text//one kind/kind}"
has_sentence "$text" 'principle' 'rule' '(^|[^a-z])two([^a-z]|$)' 'need|require' \
  || fail "the queue issue doesn't say that a principle or a rule needs two decisions of one kind: $body"
has_sentence "$text" 'tooling' '(^|[^a-z])(one|a single)([^a-z]|$)' 'need|require|enough|suffice' \
  || fail "the queue issue doesn't say that a fix for tooling needs one decision: $body"
exit 0
