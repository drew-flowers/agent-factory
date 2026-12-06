#!/usr/bin/env bash
# #161: Given a branch in the clone named acceptance/<N>, when step 4's commands run, then they check out the
# tests of origin's tag acceptance/<N>.
# Origin's tag acceptance/5 holds a test that says "the lock on origin", and has no amendment. The clone's branch
# acceptance/5 is at a commit whose test says "the branch's tests". Two cases: the clone has fetched origin's tag
# acceptance/5 too, or it hasn't. See 161-lib.sh for how the commands run.
source "$(dirname "$0")/../lib/factory.sh"

for fetched in yes no; do
  ( source "$(dirname "$0")/../lib/factory.sh"
    source "$(dirname "$0")/161-lib.sh"
    locked_repo
    g switch -q -c acceptance/5 "$LOCK_SHA"
    fx_write_test 5 "exit 1 # the branch's tests"
    fx_commit_here "Other tests"
    if [ "$fetched" = yes ]; then g fetch -q origin "refs/tags/acceptance/5:refs/tags/acceptance/5"; fi
    implement
    git -C "$WORK" rev-parse -q --verify refs/heads/acceptance/5 >/dev/null \
      || fail "setup: the clone has no branch acceptance/5"
    run_step4
    expect_seen 'the lock on origin' "the branch's tests"
  ) || { echo "case: the clone has a branch acceptance/5, and has fetched the tag: $fetched" >&2; exit 1; }
done
exit 0
