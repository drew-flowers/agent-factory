#!/usr/bin/env bash
# The gate's reasons for a risk:high issue (#388), past its acceptance tests:
# - A line of white space alone, or a list mark alone, in the "## Risk" section is empty, so it gives no reason, and
#   a section of such lines names no reason.
# - A list mark after white space goes too, and a heading "## Risk" with white space after it starts the section.
# - A thematic break ends the section after white space at either end of it, and a long one does too. A line of
#   marks with white space between them, a line that mixes "-", "*" and "_", and a line of two of them aren't
#   breaks, so each is a reason. A break before the "## Risk" heading doesn't end the section that follows it.
# - On a PR that merged already, the gate gives the same reasons as flags.
# - When the issue's body can't be read, the gate exits 1, says so, and gives no reason that the issue names none.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/../acceptance/30-lib.sh"

# The fixture: the trunk with AUTO_MERGE=off, and the PR's commits on it. 388-lib.sh finds 30-lib.sh from the folder
# of the test that sources it, so this test has helpers of its own.
gc_repo off
gc_at start; gc_name off; gc_lock off
gc_save

# rr_pr <base> <body>: PR 9 into <base> for issue 5, which is risk:high, with <body>.
rr_pr() {
  if [ "$1" = main ]; then gc_pr off off-lock off-impl; else gc_pr off off-lock off-impl milestone-2; fi
  gc_labels risk:high factory:review
  fx_state --arg b "$2" '.issues["5"].body = $b'
}
rr_milestone_flags() { sed -n '/^flags for the milestone review:$/,/^GATE:/p' "$OUT" | grep -E '^- '; }
# rr_expect_flags <case> <flag>...: the gate would merge into milestone-2 with exactly these flags.
rr_expect_flags() {
  local name="$1" want
  shift
  expect_status 0
  expect_line "GATE: WOULD MERGE into milestone-2"
  want="$(printf -- '- %s\n' "$@")"
  [ "$(rr_milestone_flags)" = "$want" ] || fail "case $name: expected the flags: $want"
}
rr_expect_no_low() { ! grep -qF "isn't risk:low" "$OUT" || fail "the gate said the risk:high issue isn't risk:low"; }

body=$'## Risk  \n   \n\t\n-\n- \n*\n  - indented mark\n\t+ tabbed mark\n\n## Docs\n- x\n'
rr_pr milestone-2 "$body"
fx_gate 9 --dry-run
rr_expect_flags edges "issue #5 is risk:high: indented mark" "issue #5 is risk:high: tabbed mark"
rr_expect_no_low

body=$'## Goal\n---\n\n## Risk\n- - -\n-*-\n**\n__\n- last\n \t---------- \t\r\nnot a reason\n'
rr_pr milestone-2 "$body"
fx_gate 9 --dry-run
rr_expect_flags breaks "issue #5 is risk:high: - -" "issue #5 is risk:high: -*-" "issue #5 is risk:high: **" \
  "issue #5 is risk:high: __" "issue #5 is risk:high: last"

rr_pr milestone-2 $'## Risk\n  \n-\n+ \n\n## Docs\n'
fx_gate 9 --dry-run
rr_expect_flags blank "issue #5 is risk:high and names no reason"

rr_pr milestone-2 $'## Risk\n- A\n- B\n'
fx_state '.pulls["9"].merged = true | .pulls["9"].state = "closed"'
fx_gate 9 --dry-run
expect_status 0
expect_line "GATE: ALREADY MERGED"
[ "$(rr_milestone_flags)" = $'- issue #5 is risk:high: A\n- issue #5 is risk:high: B' ] \
  || fail "expected the two reasons as flags of the merged PR, got: $(rr_milestone_flags)"
rr_expect_no_low

rr_pr main $'## Risk\n- A\n'
FAKE_GH_FAIL='^GET .*/issues/5$' fx_gate 9 --dry-run
expect_status 1
expect_output "can't read the body of issue #5"
! grep -qF "names no reason" "$OUT" || fail "the gate said the issue names no reason, though it couldn't read it"
state_is '.pulls["9"].merged == false'
exit 0
