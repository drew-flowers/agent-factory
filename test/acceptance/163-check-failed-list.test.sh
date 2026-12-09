#!/usr/bin/env bash
# shellcheck disable=SC2034 # expect_status, from the sourced library, reads STATUS.
# #163: Given a failing test, then the check exits 1 and lists the test after CHECK FAILED, as before.
# The tests run at the same time, and the failing one finishes last.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/163-lib.sh"
fx_rec_test "test/t1.test.sh" 0 0
fx_rec_test "test/t2.test.sh" 2 1
fx_rec_test "test/t3.test.sh" 0 0
run_check 3
expect_status 1
expect_overlap
after="$(sed -n '/^CHECK FAILED$/,$p' "$OUT")"
[ -n "$after" ] || fail "no CHECK FAILED line"
echo "$after" | grep -qxF -- "- test: test/t2.test.sh" || fail "the failing test isn't listed after CHECK FAILED"
! echo "$after" | grep -qE 'test/t[13]\.test\.sh' || fail "a passing test is listed after CHECK FAILED"
exit 0
