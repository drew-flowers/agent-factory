#!/usr/bin/env bash
# #235: Given FACTORY_CHECK_SHARD unset or empty, then the check runs every step and every test, as it does today.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/235-lib.sh"
fx_share_tests 7
all="$(cd "$CO" && find test -name '*.test.sh' | LC_ALL=C sort)"
for share in unset ""; do
  run_share "$share"
  expect_all_steps "'$share'"
  [ "$(ran)" = "$all" ] || fail "with FACTORY_CHECK_SHARD '$share', expected every test to run once, but these ran:
$(ran)"
  [ "$(result_tests)" = "$all" ] || fail "with FACTORY_CHECK_SHARD '$share', the results file has lines for:
$(result_tests)"
done
exit 0
