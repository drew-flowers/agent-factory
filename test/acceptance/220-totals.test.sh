#!/usr/bin/env bash
# #220: Given the totals row, then it sums both columns: "criteria" and "product lines".
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/183-lib.sh"
source "$(dirname "$0")/220-lib.sh"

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
expect_cell '#12' '^product lines$' 23
expect_cell '#13' '^product lines$' 118
expect_cell '#14' '^product lines$' 0
expect_cell total '^product lines$' 141
last="$(awk '/^## /{ins = ($0 ~ /^## Counts/); next} ins && /^\|/ {l = $0} END {print l}' "$OUT")"
grep -qiE '^\|[ *`]*total' <<<"$last" || fail "the table's last row isn't the totals: $last"
exit 0
