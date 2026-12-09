#!/usr/bin/env bash
# #183: Fail verdicts are the "factory-verdict: fail" lines in comments on the PRs of the issue's branch. Amendments
# are the acceptance/<N>.<k> tags on origin. Escalations are the comments on the issue that start with
# "factory-escalation:". Causes are the "factory-cause:" lines in fail verdict comments.
# So none of these count: a verdict line on the issue rather than a PR, a quoted verdict line, a PR of
# issue-120's branch for issue 12, a cause line in a pass verdict, the lock tag acceptance/12, an amendment of
# issue 120, an escalation comment on a PR, and a comment that has text before "factory-escalation:". A verdict
# after the first 100 comments counts, a verdict with CRLF line ends counts, and an annotated tag counts once.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/183-lib.sh"

m_issue 12 8
m_issue 120 8

m_pr 40 issue-120-other
m_fail 40 201 test
m_tag acceptance/120.1

m_pr 41 issue-12-sources
i=0
while [ "$i" -lt 105 ]; do m_comment 41 $((300 + i)) "a note"; i=$((i + 1)); done
m_comment 41 202 "Quoting the last round:
> factory-verdict: fail $SHA acceptance/12
factory-verdict: pass $SHA acceptance/12
factory-cause: code"
m_comment 41 203 "factory-escalation: on the PR, not the issue"
m_comment 41 204 "$(printf 'A finding.\r\nfactory-cause: tooling\r\nfactory-verdict: fail %s acceptance/12\r\n' "$SHA")"
m_fail 41 205 criterion

m_comment 12 206 "factory-verdict: fail $SHA acceptance/12
factory-cause: check"
m_comment 12 207 "Re: factory-escalation: not this one"
m_comment 12 208 " factory-escalation: not this one either"
m_tag acceptance/12
m_tag acceptance/12.1
m_tag acceptance/12.3 annotated

run_counts 8
expect_status 0
#              fail amend escal crit test check code tool other
expect_row '#12' 2 2 0 1 0 0 0 1 0
expect_row '#120' 1 1 0 0 1 0 0 0 0
expect_row total 3 3 0 1 1 0 0 1 0
exit 0
