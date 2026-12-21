#!/usr/bin/env bash
# #549: counts.sh also lists each cause over the last 3 milestones.
# - Given a cause other than code or other in a fail verdict of two of the milestones M-2, M-1 and M (those that
#   exist, from 1), then below the table counts.sh prints the line "<cause>: milestones <list>", in order of number,
#   and the line links each fail verdict comment with that cause. The script creates no issue, with or without --file.
# - Code and other get no such line. A cause in one milestone of the window only gets none, however many issues
#   of it name the cause. A milestone outside the window, such as M+1 or M-3, doesn't count.
# Each case starts from the same repo and fake GitHub.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/183-lib.sh"
fx_save repo

# history_line <cause>: the line that names the cause and "milestones", as the history prints it. Nothing when none.
history_line() {
  awk -v c="$1" '{ sub(/\r$/, ""); gsub(/[`*]/, "") }
    /^## / { ins = ($0 ~ /^## Counts[ \t]*$/) }
    ins && index($0, c ": milestones ") && !/^\|/ { print; exit }' "$OUT"
}

# issue_fail <issue> <milestone> <PR> <comment id> <cause>...: an issue of the milestone, with a PR and a fail verdict.
issue_fail() {
  local n="$1" m="$2" pr="$3" id="$4"
  shift 4
  m_issue "$n" "$m"
  m_pr "$pr" "issue-$n-x"
  m_fail "$pr" "$id" "$@"
}

# expect_line <cause> <milestones text> <url>...: the line is "<cause>: milestones <text>" and holds each URL.
expect_line() {
  local cause="$1" want="$2" line u
  shift 2
  line="$(history_line "$cause")"
  [ -n "$line" ] || fail "no history line for $cause"
  grep -qE "(^|[^a-z])$cause: milestones $want([^0-9]|\$)" <<<"$line" || fail "the line for $cause isn't '$cause: milestones $want': $line"
  for u in "$@"; do grep -qF -- "$u" <<<"$line" || fail "the line for $cause doesn't link $u: $line"; done
}

expect_no_line() {
  local line
  line="$(history_line "$1")"
  [ -z "$line" ] || fail "the history has a line for $1: $line"
}

# Example: criterion in 14 and 16, with milestone 15 between. No issue is created, with or without --file.
( issue_fail 40 14 400 4001 criterion
  issue_fail 41 15 410 4101 test
  issue_fail 60 16 600 6001 criterion
  run_counts 16
  expect_status 0
  expect_line criterion '14, 16' "$(m_url 400 4001)" "$(m_url 600 6001)"
  expect_no_line test
  [ "$(posts_to_issues)" = 0 ] || fail "the script created an issue"
  [ -z "$(cell '#40' 'fail')" ] || fail "the table has a row for issue 40"
  run_counts --file 16
  expect_status 0
  expect_line criterion '14, 16' "$(m_url 400 4001)" "$(m_url 600 6001)"
  [ "$(posts_to_issues)" = 0 ] || fail "--file created an issue for the history"
) || { echo "case: criterion in 14 and 16" >&2; exit 1; }

# code and other get no line, and each other cause gets its own.
fx_restore repo
( issue_fail 40 14 400 4001 code other test check tooling criterion
  issue_fail 60 16 600 6001 code other test check tooling criterion
  run_counts 16
  expect_status 0
  expect_no_line code
  expect_no_line other
  for c in test check tooling criterion; do expect_line "$c" '14, 16' "$(m_url 400 4001)" "$(m_url 600 6001)"; done
) || { echo "case: code and other" >&2; exit 1; }

# A cause that isn't one of the six counts as other.
fx_restore repo
( issue_fail 40 14 400 4001 bogus
  issue_fail 60 16 600 6001 bogus
  run_counts 16
  expect_status 0
  expect_no_line bogus
  expect_no_line other
) || { echo "case: unknown cause" >&2; exit 1; }

# Milestones 1 and 2 only.
fx_restore repo
( issue_fail 1 1 10 101 test
  issue_fail 2 2 20 201 test
  run_counts 2
  expect_status 0
  expect_line test '1, 2' "$(m_url 10 101)" "$(m_url 20 201)"
) || { echo "case: milestones 1 and 2" >&2; exit 1; }

# Milestone 17 isn't in the window of 16, and milestone 13 is outside it.
fx_restore repo
( issue_fail 40 14 400 4001 test
  issue_fail 41 15 410 4101 check
  issue_fail 70 17 700 7001 test
  issue_fail 30 13 300 3001 check
  issue_fail 60 16 600 6001 tooling
  run_counts 16
  expect_status 0
  expect_no_line test
  expect_no_line check
) || { echo "case: outside the window" >&2; exit 1; }

# The window is the 3 milestones up to the current one, by number, not by text; 10 sorts before 9 as text.
fx_restore repo
( issue_fail 90 9 900 9001 test
  issue_fail 100 10 1000 10001 check
  issue_fail 110 11 1100 11001 test
  issue_fail 111 11 1110 11101 check
  run_counts 11
  expect_status 0
  expect_line test '9, 11' "$(m_url 900 9001)" "$(m_url 1100 11001)"
  expect_line check '10, 11' "$(m_url 1000 10001)" "$(m_url 1110 11101)"
  run_counts 12
  expect_status 0
  expect_line test '9, 11' "$(m_url 900 9001)" "$(m_url 1100 11001)"
  expect_line check '10, 11'
  run_counts 13
  expect_status 0
  expect_no_line test
  expect_line check '10, 11'
) || { echo "case: numeric order" >&2; exit 1; }

# A cause in two issues of the current milestone only, or of one earlier milestone only: no line. Two issues of
# milestone 15 and one of 16 give "15, 16", with each verdict linked once.
fx_restore repo
( issue_fail 60 16 600 6001 criterion
  issue_fail 61 16 610 6101 criterion
  issue_fail 50 15 500 5001 test
  issue_fail 51 15 510 5101 test
  issue_fail 62 16 620 6201 check
  issue_fail 52 15 520 5201 check
  run_counts 16
  expect_status 0
  expect_no_line criterion
  expect_no_line test
  expect_line check '15, 16' "$(m_url 520 5201)" "$(m_url 620 6201)"
) || { echo "case: one milestone" >&2; exit 1; }

# A milestone with no issue, and a milestone without a fail verdict, add no line.
fx_restore repo
( issue_fail 60 16 600 6001 criterion
  m_issue 40 14
  m_pr 400 issue-40-x
  run_counts 16
  expect_status 0
  expect_no_line criterion
) || { echo "case: no verdicts" >&2; exit 1; }
exit 0
