#!/usr/bin/env bash
# shellcheck disable=SC2034 # expect_status, from the sourced library, reads STATUS.
# #217: land.sh <PR> takes one PR number. Anything else, such as no argument, an empty one, text, a sign, a decimal,
# white space or a control character around a number, a number with a leading zero, bytes that aren't valid UTF-8,
# a number too big for the tools below it, or a second argument, prints LAND: REFUSED and runs neither ci-wait.sh nor
# the gate. A whole number goes to both as it is.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/217-lib.sh"
land_repo
bad() {
  : > "$FX217/calls"
  land "$@"
  expect_status 1
  expect_result REFUSED
  expect_calls ""
}
STATUS=0; (cd "$WORK" && bash "$LAND") > "$OUT" 2>&1 || STATUS=$?
expect_status 1
expect_result REFUSED
expect_calls ""
for v in "" abc 0 -1 +9 9.5 09 "9 " " 9" $'9\n' $'9\t' $'9\x01' $'9\x1b' $'\xff' $'9\xff' "٩" 0x9 1e2 "9;ls" 99999999999999999999; do
  bad "$v"
done
bad 9 10
bad 9 ""
: > "$FX217/calls"
land 123456789
expect_status 0
expect_calls "ci 123456789;gate 123456789;"
exit 0
