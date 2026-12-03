#!/usr/bin/env bash
# #32: Given a branch that isn't issue-<N>-..., when lock-tests.sh runs, then it exits 1, makes no commit and
# pushes nothing. The branch has a new acceptance test, so the script has something to lock.
# It says why: its output names the issue-<N> form, so the exit isn't some other error.
source "$(dirname "$0")/../lib/factory.sh"
fx_repo main on
g fetch -q origin
g switch -q -c change-for-5 origin/main
fx_write_test 5 'exit 0'
before="$(git -C "$WORK" rev-parse HEAD)"
refs_before="$(git -C "$ORIGIN" for-each-ref --format='%(refname) %(objectname)')"
fx_lock
expect_status 1
grep -qF "issue-<N>" "$OUT" || fail "lock-tests.sh doesn't say the branch must be issue-<N>-..."
[ "$(git -C "$WORK" rev-parse HEAD)" = "$before" ] || fail "lock-tests.sh made a commit"
[ "$(git -C "$ORIGIN" for-each-ref --format='%(refname) %(objectname)')" = "$refs_before" ] || fail "lock-tests.sh pushed"
