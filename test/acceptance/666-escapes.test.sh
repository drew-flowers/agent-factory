#!/usr/bin/env bash
# #666: The list of verifier escapes in counts.sh's "## Counts" section, in milestone 8, which has issue 60.
# - Given type:bug issues with escape lines, in another milestone or in none, then the line "Verifier escapes: <N> (...)"
#   and one list item for each escape line, in order of issue number, then of the lines.
# - Given no type:bug issue, the last line of the section is the line with zeros.
# - The line comes after the list of narrowed criteria, and before "### Usage".
# - An issue without the label type:bug, and a PR with it, count for nothing.
# - Given a GitHub that refuses the list of the type:bug issues, it exits 2, names the call, and prints nothing.
# Each case starts from the same repo and fake GitHub.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/183-lib.sh"
source "$(dirname "$0")/666-lib.sh"
m_issue 60 8
fx_save repo
NONE='Verifier escapes: 0 (pass: 0, 0 not noted. human: 0, 0 not noted)'

# Criterion 1. Issue 9 sorts after 50 as text, and before it as a number.
( e_issue 50 7 closed $'## Goal\nFix.\n\n## Escape\n\n'"$(e_line 30 pass yes 12)"$'\n'"$(e_line 31 pass no 13)" type:bug
  e_issue 9 null open $'## Escape\r\n'"$(e_line 32 human no 14)"$'\r\n' type:bug
  e_issue 51 null open $'## Goal\nFix.' type:bug
  run_counts 8
  expect_status 0
  expect_escapes 'Verifier escapes: 3 (pass: 2, 1 not noted. human: 1, 1 not noted)' \
    "- #9: PR #32, verdict human, not noted, breaks #14 ($(e_url 9))" \
    "- #50: PR #30, verdict pass, noted, breaks #12 ($(e_url 50))" \
    "- #50: PR #31, verdict pass, not noted, breaks #13 ($(e_url 50))"
) || { echo "case: criterion 1" >&2; exit 1; }

# Criterion 2.
fx_restore repo
( run_counts 8
  expect_status 0
  last="$(counts_section | grep -v '^[ \t]*$' | tail -n 1)"
  [ "$last" = "$NONE" ] || fail "the last line of the section is: $last"
) || { echo "case: criterion 2" >&2; exit 1; }

# Criterion 3.
fx_restore repo
( m_comment 60 1 $'factory-usage:\nbuilder-60 mod-a input=1 cache_write=0 cache_read=0 output=0'
  m_pr 30 issue-60-change closed
  fx_state '.pulls["30"].body = "Closes #60\nfactory-criterion-narrowed: a -> b: why"'
  e_issue 9 null open $'## Escape\n'"$(e_line 30 pass no 60)" type:bug
  run_counts 8
  expect_status 0
  order="$(counts_section | awk '/^Narrowed criteria: 1$/ { print "narrowed" } /^- #60: a -> b/ { print "item" }
    /^Verifier escapes: 1 / { print "escapes" } /^- #9: PR #30/ { print "escape" } /^### Usage/ { print "usage" }' \
    | tr '\n' ' ')"
  [ "$order" = "narrowed item escapes escape usage " ] || fail "the order is: $order"
) || { echo "case: criterion 3" >&2; exit 1; }

# Criterion 5. GitHub's list of issues holds PRs too.
fx_restore repo
( e_issue 52 8 open $'## Escape\n'"$(e_line 30 pass no 12)" type:feature
  e_issue 53 null open $'## Escape\n'"$(e_line 31 pass no 13)" type:bug
  fx_state '.issues["53"].pull_request = {}'
  run_counts 8
  expect_status 0
  expect_escapes "$NONE"
) || { echo "case: criterion 5" >&2; exit 1; }

# Criterion 6.
fx_restore repo
( FAKE_GH_FAIL='^GET .*/issues\?.*labels=type(:|%3A)bug' run_counts 8
  expect_status 2
  grep -qE 'GET repos/\{owner\}/\{repo\}/issues\?.*labels=type(:|%3A)bug' "$OUT.err" \
    || fail "standard error doesn't name the call: $(cat "$OUT.err")"
  [ ! -s "$OUT" ] || fail "standard output isn't empty"
) || { echo "case: criterion 6" >&2; exit 1; }
exit 0
