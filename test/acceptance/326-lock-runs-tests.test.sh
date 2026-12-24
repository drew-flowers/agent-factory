#!/usr/bin/env bash
# #326: Given FACTORY_CHECK_TESTS=off in the caller's shell, when lock-tests.sh runs, then its run of the check runs
# each new test, whatever else it runs.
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

clear_records
(FACTORY_CHECK_TESTS=off bash "$WORK/.factory/check.sh" "$WORK") > "$OUT" 2>&1
[ -z "$(ran)" ] || fail "the branch's check, run with FACTORY_CHECK_TESTS=off, ran tests: $(ran | tr '\n' ' ')"

clear_records
export FACTORY_CHECK_TESTS=off
fx_lock
for t in test/acceptance/5.test.sh test/acceptance/5-more.test.sh; do
  ran | grep -qxF "$t" || fail "with FACTORY_CHECK_TESTS=off, lock-tests.sh's check didn't run $t: $(ran | tr '\n' ' ')"
done
expect_status 0
exit 0
