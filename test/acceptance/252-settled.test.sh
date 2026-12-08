#!/usr/bin/env bash
# #252: Given an escalated issue whose "factory-decision:" comment holds, as a whole word, the name of a principle
# skill, then that issue counts in a line "escalations that a principle would have settled: <N>".
# An issue counts once, however many decisions or names it has. An issue of another milestone doesn't count.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/183-lib.sh"
source "$(dirname "$0")/220-lib.sh"
source "$(dirname "$0")/252-lib.sh"

m_issue 12 8
m_issue 13 8
m_issue 14 8
m_issue 15 8
m_issue 17 9
escalate 12 101 'factory-decision: Fix it in the parser, as fix-root-causes says.'
escalate 13 111 'factory-decision: Use one type. That is `model-the-domain`.'
m_comment 13 113 'factory-decision: And fix-root-causes: fix the parser too.'
escalate 14 121 $'factory-decision: Keep the cache.\r\nThis is fix-root-causes.\r\n'
escalate 15 131 'factory-decision: Keep the cache. Write the test first.'
escalate 17 141 'factory-decision: Fix it in the parser, as fix-root-causes says.'

run_counts 8
expect_status 0
expect_settled 3
exit 0
