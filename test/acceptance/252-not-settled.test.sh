#!/usr/bin/env bash
# #252: Given a decision that names no principle, a word that only contains a principle's name, or a
# "factory-considered:" line, then it doesn't count.
# A word contains the name when a letter, a digit, an underscore or a hyphen joins the name at either end. A
# "factory-considered:" line counts neither in a decision nor in an escalation, nor as a citation in a PR.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/183-lib.sh"
source "$(dirname "$0")/220-lib.sh"
source "$(dirname "$0")/252-lib.sh"

decisions=(
  'factory-decision: Keep the cache, and write the test first.'
  'factory-decision: This is not refix-root-causes.'
  'factory-decision: This is not fix-root-causes2.'
  'factory-decision: This is not fix-root-causes_old.'
  'factory-decision: This is not pre-fix-root-causes.'
  'factory-decision: This is not fix-root-causes-later.'
  'factory-decision: This is not model-the-domains.'
  'factory-decision: This is not 1model-the-domain.'
  'factory-decision: This is not _model-the-domain.'
  "factory-decision: Keep the cache.
factory-considered: fix-root-causes doesn't settle it, nor does model-the-domain."
)
n=12
id=100
for d in "${decisions[@]}"; do
  m_issue "$n" 8
  escalate "$n" "$id" "$d"
  n=$((n + 1)); id=$((id + 10))
done
# The escalation names a principle in its factory-considered line; the decision names none.
m_issue "$n" 8
m_comment "$n" "$id" "factory-escalation: The criteria leave the cache open.
factory-considered: fix-root-causes doesn't settle it."
m_comment "$n" "$((id + 1))" 'factory-decision: Keep the cache.'
# A PR's factory-considered line isn't a citation.
m_pr 60 issue-12-a
pr_body 60 'factory-considered: fix-root-causes: it does not settle this.'
m_comment 60 301 'factory-considered: model-the-domain: it does not settle this.'

run_counts 8
expect_status 0
expect_settled 0
expect_no_citations fix-root-causes
expect_no_citations model-the-domain
exit 0
