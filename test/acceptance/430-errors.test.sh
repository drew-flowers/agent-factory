#!/usr/bin/env bash
# #430: Given gh fails on a call: pick-batch.sh exits 2, and names the call on standard error. Given an argument that
# is not a whole number: it exits 1, and prints its usage.
# The fake GitHub has a waiting issue, a decided issue with an approval PR, and a ready issue that depends on an issue
# outside the milestone, so each kind of call is made. Each case makes one kind of call fail.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/430-lib.sh"
pb_repo
pb_wait 52
pb_decided 53
pb_pr 91 "decision-53-$(pb_escalation 53)" milestone-13 open
pb_issue 9 "" none "" 12 closed
pb_issue 60 factory:ready "#9"

run_pick 13
expect_status 0
expect_print "batch 60 ready"

# fails <regex of the failed call> <regex that standard error matches>
fails() {
  FAKE_GH_FAIL="$1" run_pick 13
  expect_status 2
  grep -qE -- "$2" "$OUT.stderr" || fail "FAKE_GH_FAIL='$1': standard error doesn't name the call: $(cat "$OUT.stderr")"
}
fails '^GET repos/[^ ]*/issues\?.*milestone=13' 'issues\?.*milestone=13'
fails '^GET repos/[^ ]*/issues/52/comments' 'issues/52/comments|comments on #52'
fails '^GET repos/[^ ]*/issues/53/comments' 'issues/53/comments|comments on #53'
fails '^GET repos/[^ ]*/collaborators/' 'permission'
fails '^GET repos/[^ ]*/pulls' 'pulls'
fails '^GET repos/[^ ]*/issues/9$' 'issues/9'

for arg in "" abc 13.5 -13 +13 " 13" "13 " $'13\n' $'1\t3' 1e3 $'\xff' 0x13; do
  run_pick "$arg"
  expect_status 1
  grep -qi usage "$OUT" || fail "pick-batch.sh '$arg' printed no usage"
done
run_pick
expect_status 1
grep -qi usage "$OUT" || fail "pick-batch.sh with no argument printed no usage"
echo "PASS: 430-errors"
