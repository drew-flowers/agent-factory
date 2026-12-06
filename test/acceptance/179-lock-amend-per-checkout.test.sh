#!/usr/bin/env bash
# shellcheck disable=SC2034 # expect_status, from the sourced library, reads STATUS.
# #179: lock-tests.sh --amend unlocks the tests in its own checkout only, not in another worktree of the same
# clone on the same issue.
# The tests of issue 5 are locked. A second worktree is on issue-5-second. After --amend in the first checkout, the
# test-lock hook lets the Write tool change a test there, and still blocks it in the second worktree. --amend in
# the second worktree isn't refused as already unlocked.
source "$(dirname "$0")/../lib/factory.sh"
fx_repo main on
fx_issue_branch 5
fx_write_test 5 'exit 0'
fx_lock
expect_status 0
expect_line "locked: acceptance/5"
g fetch -q origin 'refs/tags/*:refs/tags/*'
second="$FX/second"
g worktree add -q -b issue-5-second "$second" HEAD
fx_lock --amend "the test is wrong"
expect_status 0
fx_hook Write "$WORK/test/acceptance/5.test.sh"
[ "$STATUS" = 0 ] || fail "after --amend, the hook blocks the Write tool in that checkout: exit $STATUS"
WORK="$second" fx_hook Write "$second/test/acceptance/5.test.sh"
[ "$STATUS" = 2 ] || fail "after --amend in another checkout, the hook doesn't block the Write tool: exit $STATUS"
WORK="$second" fx_lock --amend "the test is wrong here too"
expect_status 0
exit 0
