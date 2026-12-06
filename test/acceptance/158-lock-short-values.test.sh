#!/usr/bin/env bash
# shellcheck disable=SC2034 # expect_status, from the sourced library, reads STATUS.
# #158: Given a value of 9 digits or fewer, with or without leading zeros, then lock-tests.sh uses it as before.
# With no tag, FACTORY_LOCK_WAIT=3 and 000000004 wait about that many seconds, then warn of the missing tag and
# exit 0; 0 looks once and warns at once; 08 isn't octal. With 999999999, and the tag coming after 2 polls, it
# locks as usual.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/116-lib.sh"
source "$(dirname "$0")/158-lib.sh"
for pair in 3:3 000000004:4 0:0 08:8; do
  v="${pair%%:*}"; want="${pair#*:}"
  lock_repo
  start=$SECONDS
  FACTORY_LOCK_WAIT="$v" fx_lock
  took=$((SECONDS - start))
  expect_status 0
  grep -i warn "$OUT" | grep -qF acceptance/5 \
    || fail "with FACTORY_LOCK_WAIT=$v, no warning that names acceptance/5"
  [ "$took" -ge $((want - 1)) ] || fail "with FACTORY_LOCK_WAIT=$v, lock-tests.sh waited ${took}s, not $want"
  [ "$took" -le $((want + 15)) ] || fail "with FACTORY_LOCK_WAIT=$v, lock-tests.sh waited ${took}s, far more than $want"
done

lock_repo
tag_after_polls 3
PATH="$FX/158-git:$PATH" FACTORY_LOCK_WAIT=999999999 fx_lock
expect_status 0
expect_line "locked: acceptance/5"
grep -qi warn "$OUT" && fail "with FACTORY_LOCK_WAIT=999999999, lock-tests.sh warned though the tag came"
[ "$(tag_polls)" = 3 ] || fail "with FACTORY_LOCK_WAIT=999999999, expected 3 polls, got $(tag_polls)"
exit 0
