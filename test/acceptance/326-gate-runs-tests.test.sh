#!/usr/bin/env bash
# #326: Given FACTORY_CHECK_TESTS=off in the caller's shell, when the gate runs, then the gate's run of the check
# runs every test, and the gate decides as with the setting unset.
# The trunk's check is this repo's .factory/check.sh, with the fakes of 326-lib.sh. The PR's locked test and a
# test already on the trunk record that they ran. "Decides as with the setting unset": the same exit status and
# the same GATE: line. So that the test can tell, the trunk's check, run straight with off, runs no test.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/326-lib.sh"
fx_repo main on
fx_on main
cp "$CHECK" "$WORK/.factory/check.sh"
fx_steps "$WORK"
fx_rec_test "$WORK" test/old.test.sh
fx_commit main "Use this repo's check on main"
fx_issue_branch 3 main
fx_rec_test "$WORK" test/acceptance/3.test.sh
fx_commit_here "Add acceptance tests for #3"
g tag "acceptance/3"; g push -q origin refs/tags/acceptance/3
echo "change for #3" > "$WORK/change-3.txt"
fx_commit_here "Implement #3"
fx_pr_open 3 7 main
want="$(printf '%s\n' test/acceptance/3.test.sh test/old.test.sh)"

# The trunk's check honours off when it runs straight.
clear_records
(FACTORY_CHECK_TESTS=off bash "$WORK/.factory/check.sh" "$WORK") > "$OUT" 2>&1
[ -z "$(ran)" ] || fail "the trunk's check, run with FACTORY_CHECK_TESTS=off, ran tests: $(ran | tr '\n' ' ')"

clear_records
(unset FACTORY_CHECK_TESTS; fx_gate 7 --dry-run; echo "$STATUS" > "$FX/status")
unset_status="$(cat "$FX/status")"; unset_line="$(grep '^GATE: ' "$OUT")"
[ "$(ran)" = "$want" ] || fail "with FACTORY_CHECK_TESTS unset, the gate's check ran: $(ran | tr '\n' ' ')"
[ "$unset_status" = 0 ] || fail "with FACTORY_CHECK_TESTS unset, the gate didn't pass the PR"

clear_records
(export FACTORY_CHECK_TESTS=off; fx_gate 7 --dry-run; echo "$STATUS" > "$FX/status")
[ "$(ran)" = "$want" ] || fail "with FACTORY_CHECK_TESTS=off, the gate's check ran: $(ran | tr '\n' ' ')"
[ "$(cat "$FX/status")" = "$unset_status" ] || fail "with FACTORY_CHECK_TESTS=off, the gate exited $(cat "$FX/status"), not $unset_status"
[ "$(grep '^GATE: ' "$OUT")" = "$unset_line" ] || fail "with FACTORY_CHECK_TESTS=off, the gate said '$(grep '^GATE: ' "$OUT")', not '$unset_line'"
exit 0
