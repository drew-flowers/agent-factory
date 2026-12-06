#!/usr/bin/env bash
# shellcheck disable=SC2034 # expect_status, from the sourced library, reads STATUS.
# #163: Given FACTORY_CHECK_JOBS=2 and four tests that each record when they start and end, when the check runs,
# then no more than two of them run at the same time, and at some point two do.
# Given FACTORY_CHECK_JOBS=1, then the tests run one at a time.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/163-lib.sh"
for i in 1 2 3 4; do fx_rec_test "test/t$i.test.sh" 2 0; done
run_check 2
expect_status 0
m="$(max_running)"
[ "$m" = 2 ] || fail "with FACTORY_CHECK_JOBS=2, at most $m tests ran at once, not 2:
$(cat "$REC/counts")"
run_check 1
expect_status 0
m="$(max_running)"
[ "$m" = 1 ] || fail "with FACTORY_CHECK_JOBS=1, $m tests ran at once, not 1"
exit 0
