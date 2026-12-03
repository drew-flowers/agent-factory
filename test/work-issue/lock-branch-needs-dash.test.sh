#!/usr/bin/env bash
# lock-tests.sh refuses a branch whose name has no "-" after the issue number, such as issue-5 or issue-5abc:
# it exits 1, makes no commit and pushes nothing.
source "$(dirname "$0")/../lib/factory.sh"
fx_repo main on
g fetch -q origin
for name in issue-5 issue-5abc; do
  g switch -q -c "$name" origin/main
  fx_write_test 5 'exit 0'
  before="$(git -C "$WORK" rev-parse HEAD)"
  refs_before="$(git -C "$ORIGIN" for-each-ref --format='%(refname) %(objectname)')"
  fx_lock
  expect_status 1
  grep -qF "issue-<N>" "$OUT" || fail "on $name, lock-tests.sh doesn't say the branch must be issue-<N>-..."
  [ "$(git -C "$WORK" rev-parse HEAD)" = "$before" ] || fail "on $name, lock-tests.sh made a commit"
  [ "$(git -C "$ORIGIN" for-each-ref --format='%(refname) %(objectname)')" = "$refs_before" ] \
    || fail "on $name, lock-tests.sh pushed"
  rm -rf "$WORK/test/acceptance"
  g switch -q --detach origin/main
done
exit 0
