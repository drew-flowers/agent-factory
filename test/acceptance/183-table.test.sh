#!/usr/bin/env bash
# #183, #220: Given a milestone, when counts.sh <M> runs, then it prints the Counts table, which counts what each
# issue went through and sums it. The cases:
# #183: Given a milestone with two issues, when counts.sh <M> runs, then it prints a "## Counts" section with a table
# row for each issue: its fail verdicts, amendments, escalations, and the count of each cause. A last row gives the
# totals. Fail verdicts come from the PRs of the issue's branch, open or closed; amendments are the
# acceptance/<N>.<k> tags on origin; escalations are the issue's comments that start with "factory-escalation:";
# causes are the "factory-cause:" lines in fail verdicts. Issues of other milestones get no row. Without --file it
# creates no issue.
# #183: A "factory-cause:" line with a cause not in the list counts as other: an unknown word, a listed cause in
# another case, a plural, and no cause at all.
# #183: Fail verdicts are the "factory-verdict: fail" lines in comments on the PRs of the issue's branch. Amendments
# are the acceptance/<N>.<k> tags on origin. Escalations are the comments on the issue that start with
# "factory-escalation:". Causes are the "factory-cause:" lines in fail verdict comments.
# So none of these count: a verdict line on the issue rather than a PR, a quoted verdict line, a PR of
# issue-120's branch for issue 12, a cause line in a pass verdict, the lock tag acceptance/12, an amendment of
# issue 120, an escalation comment on a PR, and a comment that has text before "factory-escalation:". A verdict
# after the first 100 comments counts, a verdict with CRLF line ends counts, and an annotated tag counts once.
# #220: Given a milestone, when counts.sh runs, then its table has a "criteria" column. It holds the number of
# checklist lines in each issue's "## Acceptance criteria" section.
# Checklist lines in other sections don't count, nor do lines in the section that aren't checklist items. A checked
# item counts as an unchecked one does. A body with CRLF line endings counts as one with LF. An issue with no such
# section, or with no body, has 0.
# #220: Given the totals row, then it sums the "criteria" column.
# Each part starts from the same repo, saved once, with no issue, PR or tag.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/183-lib.sh"
source "$(dirname "$0")/220-lib.sh"
fx_save repo

# The table, its rows and its totals.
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

# Causes that count as other.
fx_restore repo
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

# What counts as a verdict, an amendment, an escalation and a cause.
fx_restore repo
m_issue 12 8
m_issue 120 8

m_pr 40 issue-120-other
m_fail 40 201 test
m_tag acceptance/120.1

m_pr 41 issue-12-sources
# 105 comments "a note", with the ids 300 to 404, as m_comment 41 <id> "a note" adds each, in one change of the state.
fx_state --arg u "$(m_url 41 '')" '.comments["41"] = ((.comments["41"] // []) + [range(300; 405) as $id
  | {id: $id, body: "a note", user: {login: "verifier"}, html_url: ($u + ($id | tostring))}])'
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

# The criteria column.
fx_restore repo
m_issue 12 8
m_issue 13 8
m_issue 14 8
m_issue 15 8
m_issue 16 8
m_issue 17 9

m_body 12 '## Goal
- [ ] a goal, not a criterion

## Acceptance criteria
- [ ] Given one, then one.
- [x] Given two, then two.
- [X] Given three, then three.
Some text that is not a checklist line.
- a plain item, not a checklist line

## Out of scope
- [ ] not a criterion either'
m_body 13 "$(printf '## Acceptance criteria\r\n- [ ] Given one, then one.\r\n- [ ] Given two, then two.\r\n\r\n## Docs\r\n- [ ] no\r\n')"
m_body 14 '## Goal
- [ ] a goal'
fx_state '.issues["15"].body = null'
m_body 16 '## Goal
Nothing.

## Acceptance criteria
- [ ] Given the last section, then it ends at the end of the body.'
m_body 17 '## Acceptance criteria
- [ ] In another milestone.'

run_counts 8
expect_status 0
hdr="$(awk '/^## /{ins = ($0 ~ /^## Counts/); next} ins && /^\|/ {print; exit}' "$OUT")"
grep -qiE '\|[ `*]*criteria[ `*]*\|' <<<"$hdr" || fail "the table has no 'criteria' column: $hdr"
expect_cell '#12' '^criteria$' 3
expect_cell '#13' '^criteria$' 2
expect_cell '#14' '^criteria$' 0
expect_cell '#15' '^criteria$' 0
expect_cell '#16' '^criteria$' 1
expect_cell total '^criteria$' 6
[ -z "$(cell '#17' '^criteria$')" ] || fail "issue 17 is in milestone 9, but it has a row"
# The columns from #183 are still there.
expect_row '#12' 0 0 0 0 0 0 0 0 0

# The totals of the criteria column.
fx_restore repo
m_issue 12 8
m_issue 13 8
m_issue 14 8
m_body 12 '## Acceptance criteria
- [ ] one
- [ ] two'
m_body 13 '## Acceptance criteria
- [ ] one
- [ ] two
- [ ] three
- [ ] four'
m_pr 30 issue-12-a closed
m_merged 30
m_file 30 src/a.sh 20 3
m_pr 31 issue-13-b closed
m_merged 31
m_file 31 src/b.sh 100 17
m_pr 32 issue-13-c closed
m_merged 32
m_file 32 src/c.sh 1 0

run_counts 8
expect_status 0
expect_cell '#12' '^criteria$' 2
expect_cell '#13' '^criteria$' 4
expect_cell '#14' '^criteria$' 0
expect_cell total '^criteria$' 6
last="$(awk '/^## /{ins = ($0 ~ /^## Counts/); next} ins && /^\|/ {l = $0} END {print l}' "$OUT")"
grep -qiE '^\|[ *`]*total' <<<"$last" || fail "the table's last row isn't the totals: $last"
exit 0
