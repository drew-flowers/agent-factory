#!/usr/bin/env bash
# #235: Given the 3 shares 1/3, 2/3 and 3/3 of the same checkout, then together they run each test exactly once.
# "Run": the test ran, and the results file of its share has a line for it. The checkout has from 1 to 11 tests.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/235-lib.sh"
for count in 1 2 3 4 5 6 7 8 9 10 11; do
  rm -rf "$CO/test"; mkdir -p "$CO/test"
  fx_share_tests "$count"
  all="$(cd "$CO" && find test -name '*.test.sh' | LC_ALL=C sort)"
  : > "$FX/ran-all"; : > "$FX/results-all"
  for k in 1 2 3; do
    run_share "$k/3"
    ran >> "$FX/ran-all"
    result_tests >> "$FX/results-all"
  done
  got="$(LC_ALL=C sort "$FX/ran-all")"
  [ "$got" = "$all" ] || fail "with $count tests, the 3 shares together ran:
$got
not each of these once:
$all"
  got="$(LC_ALL=C sort "$FX/results-all")"
  [ "$got" = "$all" ] || fail "with $count tests, the results files of the 3 shares together have lines for:
$got
not one for each of these:
$all"
done
exit 0
