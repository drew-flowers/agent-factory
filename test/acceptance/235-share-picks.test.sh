#!/usr/bin/env bash
# #235: Given FACTORY_CHECK_SHARD=2/3 and 7 test files, when .factory/check.sh . runs, then it runs only the 2nd and
# the 5th test in sorted order. The results file has a line for each of those two tests, and none for the others.
# The 7 tests are in folders, so the sorted order is of their paths from the checkout's root, not their names.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/235-lib.sh"
for t in test/a/1.test.sh test/a/2.test.sh test/a/3.test.sh test/b/0.test.sh test/b/4.test.sh test/c.test.sh \
  test/d.test.sh; do
  fx_share_test "$t"
done
run_share 2/3
want="$(printf '%s\n' test/a/2.test.sh test/b/4.test.sh)"
[ "$(ran)" = "$want" ] || fail "with FACTORY_CHECK_SHARD=2/3, expected these tests to run:
$want
but these ran:
$(ran)"
[ "$(result_tests)" = "$want" ] || fail "with FACTORY_CHECK_SHARD=2/3, expected the results file to have a line for:
$want
but it has:
$(result_tests)"
grep -qxF 'pass test/a/2.test.sh' "$FX/results" || fail "the results file has no line: pass test/a/2.test.sh"
grep -qxF 'pass test/b/4.test.sh' "$FX/results" || fail "the results file has no line: pass test/b/4.test.sh"
exit 0
