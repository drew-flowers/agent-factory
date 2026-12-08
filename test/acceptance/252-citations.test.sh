#!/usr/bin/env bash
# #252: Given a milestone whose PRs have "factory-principle:" lines in their bodies or comments, when counts.sh runs,
# then "## Counts" has a table with one row per principle name and the number of its citations, and a total.
# A PR of an issue in another milestone doesn't count. A line with CRLF counts as one with LF.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/183-lib.sh"
source "$(dirname "$0")/220-lib.sh"
source "$(dirname "$0")/252-lib.sh"

m_issue 12 8
m_issue 13 8
m_issue 17 9
m_pr 30 issue-12-a closed
m_merged 30
pr_body 30 'Closes #12

factory-principle: fix-root-causes: fixed the parser, not the caller; rejected a guard in the caller.
factory-principle: model-the-domain: one type for the range; rejected two flags.'
m_comment 30 101 'factory-principle: fix-root-causes: fixed the lock, not the retry; rejected a second retry.'
m_pr 31 issue-13-b
pr_body 31 $'Closes #13\r\nfactory-principle: model-the-domain: one table; rejected a case for each column.\r\n'
m_comment 31 102 $'A note.\r\nfactory-principle: fix-root-causes: fixed the config; rejected a default in the test.\r\n'
m_pr 32 issue-17-c
pr_body 32 'factory-principle: fix-root-causes: another milestone.'
m_comment 32 103 'factory-principle: model-the-domain: another milestone.'

run_counts 8
expect_status 0
expect_citations fix-root-causes 3
expect_citations model-the-domain 2
expect_citations total 5
exit 0
