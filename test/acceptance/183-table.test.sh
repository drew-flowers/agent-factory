#!/usr/bin/env bash
# #183: Given a milestone with two issues, when counts.sh <M> runs, then it prints a "## Counts" section with a table
# row for each issue: its fail verdicts, amendments, escalations, and the count of each cause. A last row gives the
# totals. Fail verdicts come from the PRs of the issue's branch, open or closed; amendments are the
# acceptance/<N>.<k> tags on origin; escalations are the issue's comments that start with "factory-escalation:";
# causes are the "factory-cause:" lines in fail verdicts. Issues of other milestones get no row. Without --file it
# creates no issue.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/183-lib.sh"

m_issue 12 8
m_issue 13 8
m_issue 14 9
m_issue 15 null

# Issue 12: two PRs from its branch, the first closed. Two fail verdicts, then a pass.
m_pr 30 issue-12-counts closed
m_fail 30 101 test code
m_pr 32 issue-12-counts
m_fail 32 102 check
m_comment 32 103 "factory-verdict: pass $SHA acceptance/12.2"
m_comment 12 104 "factory-escalation: the criteria contradict each other"
m_comment 12 105 "factory-decision: keep the first"
m_comment 12 106 "factory-escalation: four rounds failed"
m_tag acceptance/12
m_tag acceptance/12.1
m_tag acceptance/12.2

# Issue 13: one fail verdict with three causes.
m_pr 31 issue-13-queue
m_fail 31 107 criterion tooling test
m_tag acceptance/13

# Issue 14 is in another milestone.
m_pr 33 issue-14-other
m_fail 33 108 code
m_tag acceptance/14.1

run_counts 8
expect_status 0
grep -qx '## Counts' "$OUT" || fail "no line '## Counts'"
#              fail amend escal crit test check code tool other
expect_row '#12' 2 2 2 0 1 1 1 0 0
expect_row '#13' 1 0 0 1 1 0 0 1 0
expect_row total 3 2 2 1 2 1 1 1 0
[ -z "$(cell '#14' fail)" ] || fail "issue 14 is in milestone 9, but it has a row"
[ -z "$(cell '#15' fail)" ] || fail "issue 15 is in no milestone, but it has a row"
last="$(awk '/^## /{ins = ($0 ~ /^## Counts/); next} ins && /^\|/ {l = $0} END {print l}' "$OUT")"
grep -qiE '^\|[ *`]*total' <<<"$last" || fail "the table's last row isn't the totals: $last"
[ "$(posts_to_issues)" = 0 ] || fail "without --file, the script created an issue"
exit 0
