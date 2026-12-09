#!/usr/bin/env bash
# #61: Given neither a tag nor a refusal within FACTORY_LOCK_WAIT seconds, then lock-tests.sh prints a warning
# that names the missing tag, and exits 0.
# "A warning": a line with "warn" in it, any case, that names acceptance/5. A later comment that only mentions
# "factory-lock refused:" without starting with it isn't a refusal. lock-tests.sh waits about
# FACTORY_LOCK_WAIT seconds: at least that, and not much more.
source "$(dirname "$0")/../lib/factory.sh"
fx_repo main on
export FAKE_GH_ACTIONS=""
fx_issue_branch 5
fx_write_test 5 'exit 0'
( for _ in $(seq 1 100); do
    [ "$(fx_comments 5 2>/dev/null | wc -l | tr -d ' ')" -ge 1 ] && break
    sleep 0.2
  done
  printf 'Note: a reply would start "factory-lock refused:"' \
    | gh api repos/o/r/issues/5/comments -F body=@- >/dev/null ) &
noter=$!
start=$SECONDS
FACTORY_LOCK_WAIT=4 fx_lock
took=$((SECONDS - start))
wait "$noter"
expect_status 0
grep -i warn "$OUT" | grep -qF acceptance/5 || fail "no warning that names acceptance/5"
[ "$took" -ge 3 ] || fail "lock-tests.sh waited ${took}s, not 4"
[ "$took" -le 20 ] || fail "lock-tests.sh waited ${took}s, far more than 4"
exit 0
