#!/usr/bin/env bash
# #23: Given an issue-<N>-... branch with new tests in ACCEPTANCE_DIR, when lock-tests.sh runs, then origin
# has a branch acceptance/<N> at the commit that holds the tests.
source "$(dirname "$0")/../lib/factory.sh"
fx_repo main on
fx_issue_branch 5
fx_write_test 5 'exit 0'
fx_lock
expect_status 0
lock="$(git -C "$ORIGIN" rev-parse -q --verify refs/heads/acceptance/5)" || fail "origin has no branch acceptance/5"
git -C "$ORIGIN" cat-file -e "$lock:test/acceptance/5.test.sh" 2>/dev/null || fail "acceptance/5 doesn't hold the tests"
[ "$lock" = "$(git -C "$WORK" rev-parse HEAD)" ] || fail "acceptance/5 isn't the commit that lock-tests.sh made"
