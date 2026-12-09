#!/usr/bin/env bash
# #83: Given a relock after --amend, then the same rules hold.
# The tests are locked, then unlocked with --amend and changed. With "fail shellcheck" in the results, the relock
# exits 1, prints that line, and makes no commit, no comment and no push. With the lint fixed, the relock
# succeeds and asks for acceptance/5.1, while the changed new test still fails.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/83-fake-check.sh"
fx_repo main on
fake_check tests
fx_issue_branch 5
fx_write_test 5 'exit 1'
fx_lock
expect_status 0
fx_lock --amend "the test checks the wrong thing"
expect_status 0
fx_write_test 5 'echo changed; exit 1'
echo x > "$WORK/LINT_FAIL"
before="$(git -C "$WORK" rev-parse HEAD)"; posts="$(comment_posts)"
pushed="$(git -C "$ORIGIN" rev-parse "refs/heads/$BRANCH")"
runs="$(check_runs_count)"
fx_lock
expect_status 1
expect_output "fail shellcheck"
[ "$(check_runs_count)" -gt "$runs" ] || fail "the relock didn't run the check"
[ "$(git -C "$WORK" rev-parse HEAD)" = "$before" ] || fail "the refused relock made a commit"
[ "$(comment_posts)" = "$posts" ] || fail "the refused relock posted a comment"
[ "$(git -C "$ORIGIN" rev-parse "refs/heads/$BRANCH")" = "$pushed" ] || fail "the refused relock pushed"
rm "$WORK/LINT_FAIL"
fx_lock
expect_status 0
expect_output "acceptance/5.1"
[ "$(git -C "$WORK" rev-parse HEAD)" != "$before" ] || fail "the relock made no commit"
exit 0
