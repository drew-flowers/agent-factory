#!/usr/bin/env bash
# #515: Given an argument that is not a whole number above 0, builder-model.sh prints a usage line on standard error
# and exits 1. Given a call to GitHub fails, it names the call on standard error and exits 2.
# Issue 5 has had no builder, so each call that the answer needs is made.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/515-lib.sh"
bm_reset
bm_issue 5

run_model 5
expect_model sonnet

# usage <args...>: builder-model.sh with these arguments prints a usage line on standard error, and exits 1.
usage() {
  run_model "$@"
  expect_status 1
  grep -qi usage "$OUT.stderr" || fail "builder-model.sh $* printed no usage line on standard error"
}
usage
for arg in 0 -1 1a "" +5 " 5" "5 " 5.0 $'5\n' $'\xff'; do usage "$arg"; done

# fails <regex of the failed call> <regex that standard error matches>
fails() {
  FAKE_GH_FAIL="$1" run_model 5
  expect_status 2
  grep -qE -- "$2" "$OUT.stderr" || fail "FAKE_GH_FAIL='$1': standard error doesn't name the call: $(cat "$OUT.stderr")"
}
fails '^GET repos/[^ ]*/issues/5$' 'issues/5([^/0-9]|$)'
fails '^GET repos/[^ ]*/issues/5/comments' 'issues/5/comments'
fails '^GET repos/[^ ]*/pulls' 'pulls'
echo "PASS: 515-errors"
