#!/usr/bin/env bash
# #235: Given more shares than tests, such as 5/5 with 3 tests, then that share runs no test, prints that it has none,
# and exits 0.
# "Prints that it has none": a line of the output says "no test" or "no tests", in any case.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/235-lib.sh"
fx_share_tests 3
for share in 4/4 4/5 5/5 7/9 9/9 99/100; do
  run_share "$share"
  expect_status 0
  [ -z "$(ran)" ] || fail "with FACTORY_CHECK_SHARD=$share and 3 tests, these tests ran: $(ran)"
  [ -z "$(result_tests)" ] || fail "with FACTORY_CHECK_SHARD=$share and 3 tests, the results file has: $(result_tests)"
  grep -qiE '(^|[^[:alnum:]])no tests?([^[:alnum:]]|$)' "$OUT" \
    || fail "with FACTORY_CHECK_SHARD=$share and 3 tests, the output doesn't say that the share has no test"
done
exit 0
