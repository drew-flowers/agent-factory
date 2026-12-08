#!/usr/bin/env bash
# #252: A principle skill is a skill of the plugin, or of the repo's .claude/skills/, whose description starts with
# "Principle:". Given a decision that names a skill that isn't a principle, such as shape, then it doesn't count.
# A project skill whose description has "Principle:" later, or only whose text has it, isn't a principle; one whose
# description starts with it is, and its issue counts.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/183-lib.sh"
source "$(dirname "$0")/220-lib.sh"
source "$(dirname "$0")/252-lib.sh"

project_skill helper 'description: Use when a helper is needed. Principle: not at the start.'
project_skill notes 'description: Take notes.' 'Principle: only in the text.'
project_skill keep-it-small 'description: "Principle: keep each change small. Use when splitting work."'

m_issue 12 8
m_issue 13 8
m_issue 14 8
m_issue 15 8
m_issue 16 8
m_issue 17 8
escalate 12 101 'factory-decision: Run shape again first.'
escalate 13 111 'factory-decision: Ask verify-pr, then work-issue.'
escalate 14 121 'factory-decision: Use the helper skill: helper.'
escalate 15 131 'factory-decision: Write it in notes.'
escalate 16 141 'factory-decision: Split it, as keep-it-small says.'
m_pr 30 issue-17-a
pr_body 30 'factory-principle: shape: not a principle.
factory-principle: helper: not a principle.'

run_counts 8
expect_status 0
expect_settled 1
expect_no_citations shape
expect_no_citations helper
exit 0
