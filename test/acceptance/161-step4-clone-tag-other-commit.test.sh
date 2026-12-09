#!/usr/bin/env bash
# #161: Given a clone with its own tag acceptance/<N>.1 at another commit than origin's, when step 4's commands
# run as skills/verify-pr/SKILL.md gives them, then they check out the tests of origin's acceptance/<N>.1 into
# the base.
# Origin's acceptance/5.1 changes the test to say "the amendment on origin". The clone's acceptance/5.1, a plain
# or an annotated tag, is at a commit whose test says "the amendment in the clone". See 161-lib.sh for how the
# commands run.
source "$(dirname "$0")/../lib/factory.sh"

for kind in plain annotated; do
  ( source "$(dirname "$0")/../lib/factory.sh"
    source "$(dirname "$0")/161-lib.sh"
    locked_repo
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
exit 0
