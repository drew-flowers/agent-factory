#!/usr/bin/env bash
# #235: Given FACTORY_CHECK_SHARD=1/<n>, then the check also runs the steps that aren't tests: syntax, shellcheck,
# the ste selftest and the rules. Given any other share, it runs none of them.
# 235-lib.sh says how the test sees each step run. The checkout has 5 tests, and n ranges from 1 to 7, so some
# shares have tests and some have none.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/235-lib.sh"
fx_share_tests 5
for n in 1 2 3 4 5 6 7; do
  run_share "1/$n"
  expect_all_steps "1/$n"
  [ "$STATUS" != 0 ] || fail "with FACTORY_CHECK_SHARD=1/$n and a script with bad syntax, the check passed"
  for ((k = 2; k <= n; k++)); do
    run_share "$k/$n"
    expect_no_steps "$k/$n"
    expect_status 0
  done
done
exit 0
