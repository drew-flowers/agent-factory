#!/usr/bin/env bash
# #661: For every value of FACTORY_ONLY_TESTS and FACTORY_CHECK_SHARD in the caller's shell, the check of
# lock-tests.sh sees the same values of both as when they are unset there.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/661-lib.sh"
unset FACTORY_ONLY_TESTS FACTORY_CHECK_SHARD
fx_repo main on
fx_set main ACCEPTANCE_TESTS "'\\.test\\.sh\$'"
fx661_recording_check
fx_on main
fx661_file test/old.test.sh
fx_commit main "Add a test to the base"
fx_issue_branch 5
fx661_file test/acceptance/5.test.sh
fx661_file test/acceptance/5-lib.sh
fx_save new-test
fx661_lock
fx_lock --amend "the helper is wrong"
expect_status 0
fx661_file test/acceptance/5-lib.sh ':'
fx_save helper-only

# check_setting <state> <name> <value> <what the check must see as FACTORY_ONLY_TESTS>
check_setting() {
  ( fx_restore "$1"
    export "$2=$3"
    fx661_lock
    [ "$(cat "$FX/only")" = "$4" ] || fail "FACTORY_ONLY_TESTS was: $(cat "$FX/only")"
    [ "$(cat "$FX/shard")" = "<unset>" ] || fail "FACTORY_CHECK_SHARD was: $(cat "$FX/shard")"
  ) || { echo "in the state $1, with $2='$3'" >&2; exit 1; }
}
for state in new-test helper-only; do
  if [ "$state" = new-test ]; then want=test/acceptance/5.test.sh; else want="<unset>"; fi
  check_setting "$state" FACTORY_CHECK_SHARD 2/2 "$want"
  check_setting "$state" FACTORY_ONLY_TESTS "" "$want"
  check_setting "$state" FACTORY_ONLY_TESTS test/old.test.sh "$want"
  check_setting "$state" FACTORY_ONLY_TESTS test/no-such.test.sh "$want"
done
exit 0
