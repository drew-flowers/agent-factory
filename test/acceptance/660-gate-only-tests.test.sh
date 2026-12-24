#!/usr/bin/env bash
# #660: Given a trunk whose check runs only the tests that FACTORY_ONLY_TESTS names, and an otherwise ready PR whose
# head fails test/old.test.sh, which no lock holds, when the gate runs with FACTORY_ONLY_TESTS set to the PR's
# locked test, then it refuses with "- check failed on a clean checkout".
# The trunk's check is this repo's .factory/check.sh, with the fakes of 326-lib.sh.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/326-lib.sh"
unset FACTORY_ONLY_TESTS FACTORY_CHECK_TESTS FACTORY_CHECK_SHARD FACTORY_CHECK_JOBS
locked=test/acceptance/3.test.sh
fx_repo main on
fx_on main
cp "$CHECK" "$WORK/.factory/check.sh"
fx_steps "$WORK"
fx_rec_test "$WORK" test/old.test.sh
fx_commit main "Use this repo's check on main"
fx_issue_branch 3 main
fx_rec_test "$WORK" "$locked"
fx_commit_here "Add acceptance tests for #3"
g tag "acceptance/3"; g push -q origin refs/tags/acceptance/3
fx_rec_test "$WORK" test/old.test.sh 1
fx_commit_here "Implement #3"
fx_pr_open 3 7 main

# The scene: on the head, the trunk's check passes with the setting, and runs only the locked test.
g switch -q --detach "$HEAD_SHA"
clear_records
FACTORY_ONLY_TESTS="$locked" bash "$CHECK" "$WORK" > "$OUT" 2>&1 || fail "the check with only $locked failed"
[ "$(ran)" = "$locked" ] || fail "the check with only $locked ran: $(ran)"
g switch -q --detach origin/main

clear_records
export FACTORY_ONLY_TESTS="$locked"
fx_gate 7 --dry-run
expect_status 1
awk '$0 == "GATE: NOT READY" { below = 1 } below && $0 == "- check failed on a clean checkout" { found = 1 }
     END { exit !found }' "$OUT" || fail "no line '- check failed on a clean checkout' below GATE: NOT READY"
exit 0
