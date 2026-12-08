#!/usr/bin/env bash
# #220: Given an issue with no merged PR, then its "product lines" is 0.
# Issue 20 has an open PR and a PR that was closed without a merge. Issue 21 has no PR at all. Issue 22 has a merged
# PR, so the totals row shows that the other two add nothing.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/183-lib.sh"
source "$(dirname "$0")/220-lib.sh"

m_issue 20 8
m_issue 21 8
m_issue 22 8
m_pr 30 issue-20-open
m_file 30 src/open.sh 11 2
m_pr 31 issue-20-closed closed
m_file 31 src/closed.sh 13 4
m_pr 32 issue-22-done closed
m_merged 32
m_file 32 src/done.sh 5 1

run_counts 8
expect_status 0
expect_cell '#20' '^product lines$' 0
expect_cell '#21' '^product lines$' 0
expect_cell '#22' '^product lines$' 6
expect_cell total '^product lines$' 6
exit 0
