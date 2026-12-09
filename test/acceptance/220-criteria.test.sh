#!/usr/bin/env bash
# #220: Given a milestone, when counts.sh runs, then its table has a "criteria" column. It holds the number of
# checklist lines in each issue's "## Acceptance criteria" section.
# Checklist lines in other sections don't count, nor do lines in the section that aren't checklist items. A checked
# item counts as an unchecked one does. A body with CRLF line endings counts as one with LF. An issue with no such
# section, or with no body, has 0.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/183-lib.sh"
source "$(dirname "$0")/220-lib.sh"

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
exit 0
