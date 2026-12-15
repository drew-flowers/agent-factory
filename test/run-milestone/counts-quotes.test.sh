#!/usr/bin/env bash
# counts.sh's quotes of escalations and decisions at their edges, past the #389 acceptance tests: a mark followed by
# spaces alone, a line of spaces after it, a tab in a quote, and the quote of a decision whose first line holds only
# its mark, in both lists.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/../acceptance/183-lib.sh"
source "$(dirname "$0")/../acceptance/319-lib.sh"
source "$(dirname "$0")/../acceptance/347-lib.sh"
source "$(dirname "$0")/../acceptance/389-lib.sh"

state_batch
m_issue 12 8
m_comment 12 121 $'factory-escalation:   \n   \nWhich\tcache?'
m_comment 12 122 $'factory-decision:\n\nThe small cache.'
state_apply
run_counts 8
expect_status 0
expect_escalations 1
expect_escalation 1 12 'Which cache?' "$(m_url 12 121)" 'The small cache.' "$(m_url 12 122)"
expect_decisions 1
expect_item 1 12 'The small cache.' "$(m_url 12 122)"
expect_answers 1 'answers: Which cache?'
if decision_items | grep -qF 'factory-decision:'; then fail "the decision item quotes the mark: $(decision_items)"; fi
exit 0
