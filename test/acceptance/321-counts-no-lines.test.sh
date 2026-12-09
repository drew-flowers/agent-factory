#!/usr/bin/env bash
# #321: Given a milestone with merged issue PRs, when counts.sh writes its table, then the table has no column of
# product lines.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/183-lib.sh"

m_issue 12 8
m_issue 13 8
for b in issue-12-counts issue-13-queue; do
  fx_issue_branch "${b//[^0-9]/}"
  fx_lines 30 > "$WORK/product-$b.txt"
  fx_commit_here "Change for $b"
  g push -q origin "$BRANCH"
done
m_pr 30 issue-12-counts closed
m_pr 31 issue-13-queue closed
fx_state '.pulls["30"].merged = true | .pulls["31"].merged = true'

run_counts 8
expect_status 0
header="$(awk '/^## /{ins = ($0 ~ /^## Counts[ \t]*$/); next} ins && /^\|/ {print; exit}' "$OUT")"
[ -n "$header" ] || fail "no table in the '## Counts' section"
! grep -qiE 'lines' <<<"$header" || fail "the table has a column of lines: $header"
exit 0
