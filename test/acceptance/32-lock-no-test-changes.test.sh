#!/usr/bin/env bash
# #32: Given no changes to the tests in ACCEPTANCE_DIR, when lock-tests.sh runs, then it exits 1 and makes no
# commit. The issue branch has a committed acceptance test and a change outside ACCEPTANCE_DIR.
# It says why: its output says there are no changes, so the exit isn't some other error.
source "$(dirname "$0")/../lib/factory.sh"
fx_repo main on
fx_issue_branch 5
fx_write_test 5 'exit 0'
fx_commit_here "Add a test by hand"
echo "a change" > "$WORK/change-5.txt"
before="$(git -C "$WORK" rev-parse HEAD)"
fx_lock
expect_status 1
grep -qi "no changes" "$OUT" || fail "lock-tests.sh doesn't say there are no changes to the tests"
[ "$(git -C "$WORK" rev-parse HEAD)" = "$before" ] || fail "lock-tests.sh made a commit"
