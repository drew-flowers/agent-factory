#!/usr/bin/env bash
# #683: counts.sh counts the fail verdicts for a second copy of logic by themselves, in the column "copy".
# - One verdict with the causes copy and code: the column "copy" comes directly after "code", and the issue's row and
#   the total row each have 1 in copy, 1 in code and 0 in other.
# - "copies" and "Copy" aren't the cause: they count as other.
# - copy in two issues of one milestone, or in two milestones, gets no line outside the table.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/183-lib.sh"
fx_save repo

# issue_fail <issue> <milestone> <PR> <cause>...: an issue of the milestone, with a PR and one fail verdict.
issue_fail() {
  local n="$1" m="$2" pr="$3"
  shift 3
  m_issue "$n" "$m"
  m_pr "$pr" "issue-$n-x"
  m_fail "$pr" "${pr}1" "$@"
}

# expect_cell <row> <column> <value>: the cell of the column, whose heading is exactly <column>.
expect_cell() {
  local got
  got="$(cell "$1" "^$2\$")"
  [ "$got" = "$3" ] || fail "row $1, column $2: expected $3, got '$got'"
}

# expect_no_copy_line: no line outside the table names copy.
expect_no_copy_line() {
  local lines
  lines="$(grep -v '^|' "$OUT" | grep -iE '(^|[^a-z])copy([^a-z]|$)')"
  [ -z "$lines" ] || fail "a line outside the table names copy: $lines"
}

( issue_fail 40 8 400 copy code
  run_counts 8
  expect_status 0
  grep -qE '^\|.*\| code \| copy \|' "$OUT" || fail "no column copy directly after code: $(grep -m1 '^| Issue' "$OUT")"
  for row in '#40' total; do
    expect_cell "$row" copy 1
    expect_cell "$row" code 1
    expect_cell "$row" other 0
  done
) || { echo "case: copy and code" >&2; exit 1; }

fx_restore repo
( issue_fail 40 8 400 copies Copy
  run_counts 8
  expect_status 0
  expect_cell '#40' copy 0
  expect_cell '#40' other 2
) || { echo "case: copies and Copy" >&2; exit 1; }

fx_restore repo
( issue_fail 40 8 400 copy
  issue_fail 41 8 410 copy
  run_counts 8
  expect_status 0
  expect_cell '#40' copy 1
  expect_cell '#41' copy 1
  expect_no_copy_line
) || { echo "case: two issues" >&2; exit 1; }

fx_restore repo
( issue_fail 40 7 400 copy
  issue_fail 41 8 410 copy
  run_counts 8
  expect_status 0
  expect_cell '#41' copy 1
  expect_no_copy_line
) || { echo "case: two milestones" >&2; exit 1; }
exit 0
