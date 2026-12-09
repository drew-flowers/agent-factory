#!/usr/bin/env bash
# #61: Given new tests on issue-5-x, when lock-tests.sh runs, then it commits them, pushes issue-5-x, and posts on
# issue 5 a comment whose first line is factory-lock: <the commit>. It pushes no tag and no acceptance/* branch.
# No workflow answers, so no tag appears, and FACTORY_LOCK_WAIT is short. Origin refuses tag pushes, as a cloud
# session's proxy does, and the clone has no tag afterwards either.
source "$(dirname "$0")/../lib/factory.sh"
fx_repo main on
export FAKE_GH_ACTIONS=""
fx_reject_tags
fx_issue_branch 5
fx_write_test 5 'exit 0'
FACTORY_LOCK_WAIT=1 fx_lock
expect_status 0
sha="$(git -C "$WORK" rev-parse HEAD)"
git -C "$WORK" cat-file -e "$sha:test/acceptance/5.test.sh" 2>/dev/null || fail "HEAD doesn't hold the tests"
[ -z "$(git -C "$WORK" status --porcelain -- test/acceptance)" ] || fail "the tests aren't committed"
[ "$(git -C "$ORIGIN" rev-parse -q --verify "refs/heads/$BRANCH")" = "$sha" ] || fail "origin's $BRANCH isn't $sha"
[ "$(fx_comments 5 | wc -l | tr -d ' ')" = 1 ] || fail "expected one comment on issue 5, got: $(fx_comments 5)"
first="$(fx_comments 5 | jq -r . | head -n 1)"
[ "$first" = "factory-lock: $sha" ] || fail "the comment's first line is '$first', not 'factory-lock: $sha'"
[ -z "$(git -C "$ORIGIN" for-each-ref refs/tags)" ] || fail "origin has tags: $(git -C "$ORIGIN" for-each-ref refs/tags)"
[ -z "$(git -C "$ORIGIN" for-each-ref 'refs/heads/acceptance/*' refs/heads/acceptance)" ] \
  || fail "origin has an acceptance/* branch: $(git -C "$ORIGIN" for-each-ref refs/heads/acceptance)"
[ -z "$(git -C "$WORK" tag -l)" ] || fail "the clone has tags: $(git -C "$WORK" tag -l)"
exit 0
