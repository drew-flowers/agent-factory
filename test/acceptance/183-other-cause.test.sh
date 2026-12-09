#!/usr/bin/env bash
# #183: A "factory-cause:" line with a cause not in the list counts as other: an unknown word, a listed cause in
# another case, a plural, and no cause at all.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/183-lib.sh"

m_issue 12 8
m_issue 13 8
m_pr 30 issue-12-other
m_fail 30 101 bogus CODE tests ""
m_fail 30 102 code

run_counts 8
expect_status 0
#              fail amend escal crit test check code tool other
expect_row '#12' 2 0 0 0 0 0 1 0 4
expect_row '#13' 0 0 0 0 0 0 0 0 0
expect_row total 2 0 0 0 0 0 1 0 4
exit 0
