#!/usr/bin/env bash
# #220: Given a milestone, when counts.sh runs, then its table has a "product lines" column. It holds the lines
# changed outside ACCEPTANCE_DIR and the paths that match IGNORE_SIZE, summed over every merged PR whose branch is
# issue-<N>-<slug>.
# Here the config is setup.sh's template: ACCEPTANCE_DIR=test/acceptance, IGNORE_SIZE='(\.lock|\.uid)$'. A line
# changed is an addition or a deletion. PRs that are open, or closed without a merge, don't count. A branch counts
# only for the issue whose number it names: issue-1-z is not issue 12's. A PR that changes more than 100 files counts
# every file, past the first page.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/183-lib.sh"
source "$(dirname "$0")/220-lib.sh"

m_issue 1 8
m_issue 12 8
m_issue 13 8
m_issue 14 8

# Issue 12: two merged PRs, one closed without a merge, one open.
m_pr 30 issue-12-a closed
m_merged 30
m_file 30 src/a.sh 10 5
m_file 30 test/acceptance/12.test.sh 100 0
m_file 30 test/acceptance/12-lib.sh 3 3
m_file 30 deps.lock 7 0
m_file 30 ids/x.uid 1 1
m_file 30 test/acceptance-notes/y.txt 3 1
m_file 30 'docs/a b.md' 1 1
m_pr 31 issue-12-b closed
m_merged 31
m_file 31 README.md 2 2
m_pr 32 issue-12-c closed
m_file 32 src/closed.sh 50 0
m_pr 33 issue-12-d
m_file 33 src/open.sh 60 0
#   12: 15 + 4 + 2 from PR 30, 4 from PR 31.

# Issue 1: a merged PR whose branch starts like issue 12's but isn't. And a branch that only contains issue-12-.
m_pr 34 issue-1-z closed
m_merged 34
m_file 34 src/z.sh 7 0
m_pr 35 xissue-12-a closed
m_merged 35
m_file 35 src/x.sh 9 0

# Issue 13: one merged PR that changes 150 files, a line added and a line deleted in each.
m_pr 36 issue-13-big closed
m_merged 36
fx_state '.pulls["36"].files = [range(150) | {filename: "src/f\(.).sh", status: "modified", additions: 1,
  deletions: 1, changes: 2}]'

# Issue 14: a merged PR that changes only tests and ignored paths.
m_pr 37 issue-14-tests closed
m_merged 37
m_file 37 test/acceptance/14.test.sh 40 0
m_file 37 Cargo.lock 12 30

run_counts 8
expect_status 0
hdr="$(awk '/^## /{ins = ($0 ~ /^## Counts/); next} ins && /^\|/ {print; exit}' "$OUT")"
grep -qiE '\|[ `*]*product lines[ `*]*\|' <<<"$hdr" || fail "the table has no 'product lines' column: $hdr"
expect_cell '#1' '^product lines$' 7
expect_cell '#12' '^product lines$' 25
expect_cell '#13' '^product lines$' 300
expect_cell '#14' '^product lines$' 0
expect_cell total '^product lines$' 332
exit 0
