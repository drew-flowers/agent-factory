#!/usr/bin/env bash
# #661: Given an issue branch with no commit of its own, whose check is this repo's .factory/check.sh, a test on the
# base and two new test files, of which one fails, when lock-tests.sh runs, then its check runs exactly the two new
# tests, and the script exits 0 and asks for the lock. This holds with a passing test on the base and with a
# failing one.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/326-lib.sh"
fx_repo main on
fx_on main
cp "$CHECK" "$WORK/.factory/check.sh"
fx_steps "$WORK"
fx_commit main "Use this repo's check on main"
fx_save repo

for old in 0 1; do
  ( fx_restore repo
    fx_on main
    fx_rec_test "$WORK" test/old.test.sh "$old"
    fx_commit main "Add a test to the base"
    fx_issue_branch 5 main
    fx_rec_test "$WORK" test/acceptance/5.test.sh 1
    fx_rec_test "$WORK" test/acceptance/5-more.test.sh
    clear_records
    fx_lock
    expect_status 0
    [ "$(ran)" = "$(printf '%s\n' test/acceptance/5-more.test.sh test/acceptance/5.test.sh)" ] \
      || fail "the check didn't run exactly the two new tests: $(ran | tr '\n' ' ')"
    fx_comments 5 | jq -r . | grep -qxF "factory-lock: $(git -C "$WORK" rev-parse HEAD)" || fail "no request for the lock"
  ) || { echo "with the base's test exiting $old" >&2; exit 1; }
done
exit 0
