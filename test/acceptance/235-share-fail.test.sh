#!/usr/bin/env bash
# #235: Given a failing test in share 2, then share 2's check fails and names it, and share 1's doesn't.
# The checkout's scripts are good here, so nothing in share 1 fails. "Names it": the output has the failing test's
# path, and the results file says "fail <path>". It holds with 2 shares and with 3.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/235-lib.sh"
rm -f "$CO/bin/broken.sh"
fx_share_tests 4
for n in 2 3; do
  fx_share_test test/t02.test.sh 1
  run_share "2/$n"
  expect_status 1
  expect_output test/t02.test.sh
  grep -qxF 'fail test/t02.test.sh' "$FX/results" \
    || fail "with FACTORY_CHECK_SHARD=2/$n, the results file has no line: fail test/t02.test.sh"
  run_share "1/$n"
  expect_status 0
  if grep -qF t02 "$FX/results"; then fail "with FACTORY_CHECK_SHARD=1/$n, the results file names test/t02.test.sh"; fi
  fx_share_test test/t02.test.sh 0
done
exit 0
