#!/usr/bin/env bash
# #183: Given --file and a queue issue that an earlier run created for the same cause and milestone, open or closed,
# then the script creates no second one. A cause that comes up later in two issues still gets its own.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/183-lib.sh"

m_issue 12 8
m_issue 13 8
m_pr 30 issue-12-a
m_fail 30 101 test
m_pr 31 issue-13-b
m_fail 31 102 test

run_counts --file 8
expect_status 0
[ "$(posts_to_issues)" = 1 ] || fail "the first run should create one issue, not $(posts_to_issues)"
run_counts --file 8
expect_status 0
[ "$(posts_to_issues)" = 1 ] || fail "a second run created another issue while the first is open"

fx_state '.issues |= with_entries(if .value.number > 31 then .value.state = "closed"
  | .value.state_reason = "completed" else . end)'
run_counts --file 8
expect_status 0
[ "$(posts_to_issues)" = 1 ] || fail "a run created another issue after the first was closed"

m_fail 30 103 check
m_fail 31 104 check
run_counts --file 8
expect_status 0
[ "$(posts_to_issues)" = 2 ] || fail "check is now in two issues: expected a second issue, for it, got $(posts_to_issues)"
exit 0
