#!/usr/bin/env bash
# #183: Given a cause in one issue only, then the script creates no queue issue for it, even when that issue's
# verdicts name it several times, on two PRs, or an issue of another milestone names it too.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/183-lib.sh"

m_issue 12 8
m_issue 13 8
m_issue 14 9
m_pr 30 issue-12-a closed
m_fail 30 101 check criterion test
m_pr 31 issue-12-a
m_fail 31 102 check criterion
m_fail 31 103 check
m_pr 32 issue-13-b
m_fail 32 104 code tooling
m_pr 33 issue-14-c
m_fail 33 105 test tooling

run_counts --file 8
expect_status 0
#              fail amend escal crit test check code tool other
expect_row '#12' 3 0 0 2 1 3 0 0 0
[ "$(posts_to_issues)" = 0 ] || fail "each cause is in one issue of the milestone, but the script created an issue"
exit 0
