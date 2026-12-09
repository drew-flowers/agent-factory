#!/usr/bin/env bash
# shellcheck disable=SC2034 # expect_status, from the sourced library, reads STATUS.
# #163: Given two tests that each print several lines, then the output shows each test's lines together, followed by
# its ok or FAIL line, in path order.
# The tests run at the same time, print to stdout and stderr, and the first in path order finishes last.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/163-lib.sh"
fx_rec_test "test/t1.test.sh" 2 1 "t1: one" "t1: two" "t1: three" "t1: four"
fx_rec_test "test/t2.test.sh" 0 0 "t2: one" "t2: two" "t2: three" "t2: four"
run_check 2
expect_status 1
expect_overlap
want="$(printf '%s\n' "t1: one" "t1: two" "t1: three" "t1: four" "FAIL test/t1.test.sh" \
  "t2: one" "t2: two" "t2: three" "t2: four" "ok   test/t2.test.sh")"
got="$(grep -E '^(t[12]: |ok   test/|FAIL test/)' "$OUT")"
[ "$got" = "$want" ] || fail "the tests' lines aren't grouped in path order:
$(diff <(echo "$want") <(echo "$got"))"
exit 0
