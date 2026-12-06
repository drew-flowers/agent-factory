#!/usr/bin/env bash
# shellcheck disable=SC2034 # expect_status, from the sourced library, reads STATUS.
# #173: Given a rule that exits 2, when the check runs, then the check fails, prints that the rule broke with its
# exit code, and writes `fail rule:<name>`. Any exit but 0 and 1 means the rule broke, so 3 does too.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/173-lib.sh"
for rc in 2 3; do
  rm -rf "$CO/.factory/rules"
  fx_rule a.sh "exit $rc"
  run_check
  expect_status 1
  grep -E "a\.sh" "$OUT" | grep -i "broke" | grep -qE "(^|[^0-9])$rc([^0-9]|$)" \
    || fail "no line names a.sh, says that it broke, and gives its exit code $rc"
  expect_result_line "fail rule:a.sh"
done
exit 0
