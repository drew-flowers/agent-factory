#!/usr/bin/env bash
# #235: Given FACTORY_CHECK_SHARD set to 0/3, 4/3, 3, a/b, 1/0 or -1/2, then the check runs nothing, says that the
# value must be <k>/<n> with k from 1 to n, and exits non-zero.
# "Says": the output has "FACTORY_CHECK_SHARD" and "<k>/<n>". "Runs nothing": no test and no step that isn't a test.
# The other values here aren't <k>/<n> either: k and n are each a run of the digits 0 to 9, with nothing around them.
# Like FACTORY_CHECK_JOBS (#163), a run of digits is a whole number, with leading zeros or with too many digits for
# a number, so the values in the second list are good.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/235-lib.sh"
fx_share_tests 3
for v in 0/3 4/3 3 a/b 1/0 -1/2 0/0 00/3 2/1 1/ /3 / 1//3 1/2/3 +1/3 1/+3 " 1/3" "1/3 " "1 /3" "1/ 3" $'1/3\n' \
  $'\t1/3' 1.0/3 1/3.0 1e0/3 0x1/3 1/-3 '1\/3' $'1/3\x01' $'\xff' $'1/\xfe3' $'\xd9\xa1/3' '$(echo 1)/3' '*' \
  '1/*' 99999999999999999999/3 1/2/ 1-3; do
  q="$(printf %q "$v")"
  run_share "$v"
  [ "$STATUS" != 0 ] || fail "with FACTORY_CHECK_SHARD=$q, the check exited 0"
  [ -z "$(ran)" ] || fail "with FACTORY_CHECK_SHARD=$q, these tests ran: $(ran)"
  expect_no_steps "$q"
  grep -qF FACTORY_CHECK_SHARD "$OUT" || fail "with FACTORY_CHECK_SHARD=$q, the output doesn't name FACTORY_CHECK_SHARD"
  grep -qF '<k>/<n>' "$OUT" || fail "with FACTORY_CHECK_SHARD=$q, the output doesn't say <k>/<n>"
done
for v in 01/3 001/0003 3/03 1/99999999999999999999 099999999999999999999/99999999999999999999; do
  run_share "$v"
  if grep -qF '<k>/<n>' "$OUT"; then fail "FACTORY_CHECK_SHARD=$v is <k>/<n>, but the check refused it"; fi
  case "$v" in
    1/* | 0*1/*)
      [ "$(ran)" = test/t01.test.sh ] || fail "with FACTORY_CHECK_SHARD=$v, expected test/t01.test.sh to run, but these ran: $(ran)" ;;
    3/*)
      [ "$(ran)" = test/t03.test.sh ] || fail "with FACTORY_CHECK_SHARD=$v, expected test/t03.test.sh to run, but these ran: $(ran)"
      expect_status 0 ;;
    *)
      [ -z "$(ran)" ] || fail "with FACTORY_CHECK_SHARD=$v, these tests ran: $(ran)"
      expect_status 0 ;;
  esac
done
exit 0
