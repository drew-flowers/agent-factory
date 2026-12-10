#!/usr/bin/env bash
# counts.sh's principles at their edges, past the #252 acceptance tests: the front matter of a skill, the forms of a
# citation, a decision with no escalation, and a name at the ends of a line. The changes to the fake GitHub run as one
# jq call.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/../acceptance/183-lib.sh"
source "$(dirname "$0")/../acceptance/220-lib.sh"
source "$(dirname "$0")/../acceptance/252-lib.sh"
source "$(dirname "$0")/../acceptance/319-lib.sh"

# "Principle:" in a description that isn't in the front matter, or in a file with no front matter.
mkdir -p "$WORK/.claude/skills/late" "$WORK/.claude/skills/bare"
printf -- '---\nname: late\n---\ndescription: Principle: after the front matter.\n' > "$WORK/.claude/skills/late/SKILL.md"
printf -- 'description: Principle: no front matter.\n' > "$WORK/.claude/skills/bare/SKILL.md"
project_skill "o.k_1" 'description:   Principle: odd but valid name.'

state_batch
m_issue 12 8
m_issue 13 8
m_issue 14 8
m_issue 15 8
m_pr 30 issue-12-a
pr_body 30 'factory-principle: `fix-root-causes`: in backticks.
factory-principle:**model-the-domain**: in asterisks, with no space.
factory-principle: late: not a principle.
factory-principle: bare: not a principle.
factory-principle: o.k_1: a principle.
 factory-principle: fix-root-causes: not from the first byte.
factory-principle:
factory-principle: : no name.'
# A decision with no escalation doesn't count.
m_comment 13 101 'factory-decision: fix-root-causes'
# A name alone on the decision's first line, and at the end of a line.
escalate 14 111 'factory-decision:fix-root-causes'
escalate 15 121 'factory-decision: Keep it.
As in o.k_1'
state_apply

run_counts 8
expect_status 0
expect_citations fix-root-causes 1
expect_citations model-the-domain 1
expect_citations o.k_1 1
expect_citations total 3
expect_citations attack-the-premise 0
[ -z "$(citations late)" ] || fail "late has a row"
[ -z "$(citations bare)" ] || fail "bare has a row"
[ -z "$(citations shape)" ] || fail "shape has a row"
expect_settled 2
exit 0
