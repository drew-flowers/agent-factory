#!/usr/bin/env bash
# #161: Given no amendment on origin, then step 4 uses origin's acceptance/<N>.
# Origin's acceptance/5 holds a test that says "the lock on origin", and origin has no acceptance/5.<k>. The clone
# has a tag acceptance/5.1 of its own, plain or annotated, at a commit whose test says "a clone-only amendment".
# In a third case the clone also has its own tag acceptance/5 at a commit whose test says "the clone's lock".
# Step 4's commands check out the test that says "the lock on origin" into the base. See 161-lib.sh for how the
# commands run.
source "$(dirname "$0")/../lib/factory.sh"

for kind in plain annotated own-lock; do
  ( source "$(dirname "$0")/../lib/factory.sh"
    source "$(dirname "$0")/161-lib.sh"
    locked_repo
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
