#!/usr/bin/env bash
# #161: Given a clone whose own lock tags or branches differ from origin's lock tags, when step 4's commands run as
# skills/verify-pr/SKILL.md gives them, then they check out the tests of origin's newest lock into the base.
# - The clone has its own tag acceptance/<N>.1 at another commit than origin's: they check out the tests of
#   origin's acceptance/<N>.1. Origin's acceptance/5.1 changes the test to say "the amendment on origin". The
#   clone's acceptance/5.1, a plain or an annotated tag, is at a commit whose test says "the amendment in the clone".
# - The clone has a branch named acceptance/<N>: they check out the tests of origin's tag acceptance/<N>. Origin's
#   tag acceptance/5 has no amendment. The clone's branch acceptance/5 is at a commit whose test says "the branch's
#   tests". Two cases: the clone has fetched origin's tag acceptance/5 too, or it hasn't.
# - Origin has no amendment: step 4 uses origin's acceptance/<N>. The clone has a tag acceptance/5.1 of its own,
#   plain or annotated, at a commit whose test says "a clone-only amendment". In a third case the clone also has
#   its own tag acceptance/5 at a commit whose test says "the clone's lock".
# In each case origin's acceptance/5 holds a test that says "the lock on origin". See 161-lib.sh for how the
# commands run. Each case starts from the saved fixture "locked", the repo that locked_repo makes.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/161-lib.sh"

locked_repo
fx_save locked

for kind in plain annotated; do
  ( fx_restore locked
    fx_write_test 5 'exit 1 # the amendment on origin'
    fx_commit_here "Amend acceptance tests for #5"
    lock_on_origin acceptance/5.1
    g switch -q -c other-tests "$LOCK_SHA"
    fx_write_test 5 'exit 1 # the amendment in the clone'
    fx_commit_here "Other tests"
    clone_tag "$kind" acceptance/5.1
    implement
    [ "$(git -C "$WORK" rev-parse 'refs/tags/acceptance/5.1^{commit}')" != "$(fx_tag acceptance/5.1)" ] \
      || fail "setup: the clone's acceptance/5.1 is at origin's commit"
    run_step4
    expect_seen 'the amendment on origin' 'the amendment in the clone'
  ) || { echo "case: a $kind tag acceptance/5.1 in the clone at another commit" >&2; exit 1; }
done

for fetched in yes no; do
  ( fx_restore locked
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

for kind in plain annotated own-lock; do
  ( fx_restore locked
    g switch -q -c other-tests "$LOCK_SHA"
    if [ "$kind" = own-lock ]; then
      fx_write_test 5 "exit 1 # the clone's lock"
      fx_commit_here "Other lock"
      clone_tag annotated acceptance/5
    fi
    fx_write_test 5 'exit 1 # a clone-only amendment'
    fx_commit_here "Other tests"
    if [ "$kind" = plain ]; then clone_tag plain acceptance/5.1; else clone_tag annotated acceptance/5.1; fi
    implement
    [ -z "$(git -C "$ORIGIN" tag -l 'acceptance/5.*')" ] || fail "setup: origin has an amendment"
    run_step4
    expect_seen 'the lock on origin' 'a clone-only amendment'
    if grep -qF "the clone's lock" "$FX/seen/5.test.sh"; then fail "step 4 used the clone's acceptance/5"; fi
  ) || { echo "case: no amendment on origin, and in the clone: $kind" >&2; exit 1; }
done
exit 0
