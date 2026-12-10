#!/usr/bin/env bash
# #326: Given FACTORY_CHECK_TESTS=off in the caller's shell, when lock-tests.sh runs, then its run of the check runs
# every test.
# The branch's check is this repo's .factory/check.sh, with the fakes of 326-lib.sh. A test already on the base
# and the two new tests record that they ran; one new test fails, as new tests may. So that the test can tell, the
# branch's check, run straight with off, runs no test.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/326-lib.sh"
fx_repo main on
fx_on main
cp "$CHECK" "$WORK/.factory/check.sh"
fx_steps "$WORK"
fx_rec_test "$WORK" test/old.test.sh
fx_commit main "Use this repo's check on main"
fx_issue_branch 5 main
fx_rec_test "$WORK" test/acceptance/5.test.sh 1
fx_rec_test "$WORK" test/acceptance/5-more.test.sh
want="$(printf '%s\n' test/acceptance/5-more.test.sh test/acceptance/5.test.sh test/old.test.sh)"

clear_records
(FACTORY_CHECK_TESTS=off bash "$WORK/.factory/check.sh" "$WORK") > "$OUT" 2>&1
[ -z "$(ran)" ] || fail "the branch's check, run with FACTORY_CHECK_TESTS=off, ran tests: $(ran | tr '\n' ' ')"

clear_records
export FACTORY_CHECK_TESTS=off
fx_lock
[ "$(ran)" = "$want" ] || fail "with FACTORY_CHECK_TESTS=off, lock-tests.sh's check ran: $(ran | tr '\n' ' ')"
expect_status 0
exit 0
