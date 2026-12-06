#!/usr/bin/env bash
# shellcheck disable=SC2034 # expect_status, from the sourced library, reads STATUS.
# #163: Given FACTORY_CHECK_JOBS that is 0 or isn't a run of digits, then the check fails and names the value.
# A run of digits above 0 is a good value, with leading zeros or with too many digits for a number.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/163-lib.sh"
fx_rec_test "test/t1.test.sh" 0 0
fx_rec_test "test/t2.test.sh" 0 0
for v in 0 00 000 abc -1 +2 " 2" "2 " $'2\n' $'\t2' 2.5 1e3 0x2 2abc "1 2" $'\xff' $'2\xfe' $'2\x01' $'\x1b[0m' \
  '$(echo 2)' '*'; do
  run_check "$v"
  [ "$STATUS" = 1 ] || fail "with FACTORY_CHECK_JOBS=$(printf %q "$v"), expected exit status 1, got $STATUS"
  expect_output FACTORY_CHECK_JOBS
  out="$(cat "$OUT"; echo .)"
  (export LC_ALL=C; [[ "$out" == *"$v"* ]]) \
    || fail "with FACTORY_CHECK_JOBS=$(printf %q "$v"), the output doesn't name the value"
done
for v in 1 08 0002 99999999999999999999; do
  run_check "$v"
  [ "$STATUS" = 0 ] || fail "with FACTORY_CHECK_JOBS=$v, expected exit status 0, got $STATUS"
done
exit 0
