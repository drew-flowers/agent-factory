#!/usr/bin/env bash
# #61: Given the tag acceptance/5 appears on origin while lock-tests.sh waits, then it exits 0 and prints
# locked: acceptance/5.
# The tag appears a few seconds after the comment, so a script that looks only once misses it. It prints no
# warning, and it stops waiting well before FACTORY_LOCK_WAIT runs out.
source "$(dirname "$0")/../lib/factory.sh"
fx_repo main on
export FAKE_GH_ACTIONS=""
fx_issue_branch 5
fx_write_test 5 'exit 0'
# Stands in for the workflow: once the comment is there, wait, then tag its commit on origin.
( for _ in $(seq 1 100); do
    sha="$(fx_comments 5 2>/dev/null | jq -r . | sed -n 's/^factory-lock: //p' | head -n 1)"
    [ -n "$sha" ] && break
    sleep 0.2
  done
  sleep 3
  git -C "$ORIGIN" tag acceptance/5 "$sha" ) &
tagger=$!
start=$SECONDS
FACTORY_LOCK_WAIT=40 fx_lock
took=$((SECONDS - start))
wait "$tagger"
expect_status 0
expect_line "locked: acceptance/5"
grep -qi warn "$OUT" && fail "lock-tests.sh warned though the tag appeared"
[ "$took" -lt 30 ] || fail "lock-tests.sh took ${took}s, so it didn't see the tag when it appeared"
[ "$(fx_tag acceptance/5)" = "$(git -C "$WORK" rev-parse HEAD)" ] || fail "setup: the tag isn't at HEAD"
exit 0
