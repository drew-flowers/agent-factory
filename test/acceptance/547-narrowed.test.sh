#!/usr/bin/env bash
# #547: The list of narrowed criteria in counts.sh's "## Counts" section.
# - Given a PR body of an issue of the milestone with a line "factory-criterion-narrowed: old -> new: decision", then
#   "## Counts" has a line "Narrowed criteria: <N>", and below it one list item for each such line: its issue, the text
#   after the mark and the URL of the PR.
# - The items come in order of issue number, then in the order of the PRs, then in the order of the lines.
# - A line counts only when it starts a line of the body. With no such line, the line is "Narrowed criteria: 0".
# - The line and its items come before the part "### Usage".
# Each case starts from the same repo and fake GitHub.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/183-lib.sh"
source "$(dirname "$0")/517-lib.sh"
source "$(dirname "$0")/547-lib.sh"
fx_save repo

# One line.
( m_issue 12 8
  n_pr 30 issue-12-counts $'Closes #12\nfactory-criterion-narrowed: old words -> new words: the owner chose it'
  run_counts 8
  expect_status 0
  expect_narrowed 1
  expect_narrowed_item 1 12 'old words -> new words: the owner chose it' 'https://github.com/o/r/pull/30'
) || { echo "case: one line" >&2; exit 1; }

# Three lines. Issue 9 sorts after 12 as text, and before it as a number.
# The PRs of issue 12 come in the order of their numbers, not as GitHub lists them (newest first).
fx_restore repo
( m_issue 9 8
  m_issue 12 8
  m_issue 13 8
  m_issue 14 9
  n_pr 41 issue-12-late $'factory-criterion-narrowed: c -> d: second PR'
  n_pr 40 issue-12-early $'Closes #12\nfactory-criterion-narrowed: a -> b: first line\r\nA note.\nfactory-criterion-narrowed: e -> f: second line'
  n_pr 42 issue-13-queue $'factory-criterion-narrowed: g -> h: other issue'
  n_pr 43 issue-9-first $'factory-criterion-narrowed: i -> j: lowest issue'
  n_pr 44 issue-14-other $'factory-criterion-narrowed: k -> l: another milestone'
  run_counts 8
  expect_status 0
  expect_narrowed 5
  expect_narrowed_item 1 9 'i -> j: lowest issue' 'https://github.com/o/r/pull/43'
  expect_narrowed_item 2 12 'a -> b: first line' 'https://github.com/o/r/pull/40'
  expect_narrowed_item 3 12 'e -> f: second line' 'https://github.com/o/r/pull/40'
  expect_narrowed_item 4 12 'c -> d: second PR' 'https://github.com/o/r/pull/41'
  expect_narrowed_item 5 13 'g -> h: other issue' 'https://github.com/o/r/pull/42'
  if grep -q $'\r' "$OUT"; then fail "the output holds a CR"; fi
) || { echo "case: order" >&2; exit 1; }

# No line at its start.
fx_restore repo
( m_issue 12 8
  n_pr 30 issue-12-counts $'see factory-criterion-narrowed: x\n factory-criterion-narrowed: indented\nCloses #12'
  run_counts 8
  expect_status 0
  expect_narrowed 0
) || { echo "case: none" >&2; exit 1; }

# The part comes before "### Usage".
fx_restore repo
( m_issue 12 8
  n_pr 30 issue-12-counts $'factory-criterion-narrowed: a -> b: why'
  p_usage 12 10 'builder-12 mod-a input=1 cache_write=0 cache_read=0 output=0'
  run_counts 8
  expect_status 0
  expect_narrowed 1
  at="$(grep -n -i '^narrowed criteria:' "$OUT" | head -n 1 | cut -d: -f1)"
  usage="$(grep -n '^### Usage' "$OUT" | head -n 1 | cut -d: -f1)"
  [ -n "$at" ] && [ -n "$usage" ] && [ "$at" -lt "$usage" ] || fail "the line is at $at, the Usage part at $usage"
) || { echo "case: before usage" >&2; exit 1; }
exit 0
