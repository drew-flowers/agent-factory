#!/usr/bin/env bash
# shellcheck disable=SC2034 # expect_status, from the sourced library, reads STATUS.
# #179: Given a .factory/config with CRLF line endings, as a Windows checkout may write it, when lock-tests.sh runs
# with new tests, then it reads the settings as with LF endings: it commits the test in ACCEPTANCE_DIR and posts
# factory-lock: <the commit> on the issue.
# No workflow answers, and FACTORY_LOCK_WAIT is 0, so it warns of the missing tag and exits 0.
source "$(dirname "$0")/../lib/factory.sh"
fx_repo main on
export FAKE_GH_ACTIONS=""
sed $'s/$/\r/' "$WORK/.factory/config" > "$FX/config.crlf"
mv "$FX/config.crlf" "$WORK/.factory/config"
grep -q $'\r$' "$WORK/.factory/config" || fail "setup: the config has no CRLF line endings"
fx_commit_here "CRLF config"
g push -q origin main
fx_issue_branch 5
fx_write_test 5 'exit 0'
FACTORY_LOCK_WAIT=0 fx_lock
expect_status 0
[ "$(git -C "$WORK" log -1 --format=%s)" = "Add acceptance tests for #5" ] || fail "no lock commit"
git -C "$WORK" diff --name-only HEAD^ HEAD | grep -qxF test/acceptance/5.test.sh || fail "the lock commit lacks the test"
sha="$(git -C "$WORK" rev-parse HEAD)"
fx_comments 5 | jq -r 'split("\n")[0]' | grep -qxF "factory-lock: $sha" || fail "no factory-lock: $sha on issue 5"
exit 0
