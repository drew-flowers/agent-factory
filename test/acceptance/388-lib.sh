# shellcheck shell=bash
# For #388's tests: the gate's flag for a risk:high issue names the lines of the issue's "## Risk" section. One
# fixture, from 30-lib.sh: the trunk main with AUTO_MERGE=off (named off) and with AUTO_MERGE=on (named on), each with
# the locked test and the implementation of issue 5 on top. Each case restores it and runs the gate on PR 9.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/30-lib.sh"

# rr_fixture: build and save the fixture.
rr_fixture() {
  gc_repo off
  gc_at start; gc_name off; gc_lock off
  gc_at start; gc_set AUTO_MERGE on; gc_name on; gc_lock on
  gc_save
}

# rr_pr <base> <body>: PR 9 for issue 5, which has the labels risk:high and factory:review, and no risk:low. <base>
# is milestone-2, with AUTO_MERGE=off on the trunk, or main, with AUTO_MERGE=on, so the issue's label is the only
# rule that applies. The issue's body is <body>, exactly as given. A <body> of "-" leaves the issue with no body.
rr_pr() {
  if [ "$1" = main ]; then gc_pr on on-lock on-impl; else gc_pr off off-lock off-impl milestone-2; fi
  gc_labels risk:high factory:review
  [ "$2" = - ] || fx_state --arg b "$2" '.issues["5"].body = $b'
}

# rr_milestone_flags: the lines that the gate gave under "flags for the milestone review:", exactly as it gave them.
rr_milestone_flags() { sed -n '/^flags for the milestone review:$/,/^GATE:/p' "$OUT" | grep -E '^- '; }

# rr_expect_flags <case> <flag>...: into milestone-2, the gate merges, or would merge, and gives exactly these flags,
# in this order. Each <flag> is the text of a flag line after "- ".
rr_expect_flags() {
  local name="$1" got want
  shift
  expect_status 0
  grep -qE '^GATE: (MERGED|WOULD MERGE) into milestone-2$' "$OUT" || fail "case $name: the gate didn't merge into milestone-2"
  got="$(rr_milestone_flags)"
  want="$(printf -- '- %s\n' "$@")"
  [ "$got" = "$want" ] || fail "case $name: expected the flags:
$want
got:
$got"
}

# rr_expect_no_low: the gate's output has no line that says the issue isn't risk:low.
rr_expect_no_low() {
  ! grep -qF "isn't risk:low" "$OUT" || fail "the gate said the risk:high issue isn't risk:low"
}
