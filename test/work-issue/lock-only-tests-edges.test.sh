#!/usr/bin/env bash
# The FACTORY_ONLY_TESTS of lock-tests.sh's check comes from the config's ACCEPTANCE_TESTS, not the caller's shell. A
# renamed test is named by its new path alone, and an amendment that only deletes a test leaves the setting unset.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/../acceptance/661-lib.sh"
fx_repo main on
fx661_recording_check
fx_issue_branch 5
d=test/acceptance
fx661_file "$d/5.test.sh"
fx661_file "$d/5-more.test.sh" 'echo more'
fx661_file "$d/5-lib.sh" ':'
export ACCEPTANCE_TESTS='no-file-matches-this'
fx661_lock
expect_only "$d/5.test.sh" "$d/5-more.test.sh" "$d/5-lib.sh"
fx_save locked

( fx_lock --amend "the name is wrong"
  expect_status 0
  g mv "$d/5-more.test.sh" "$d/5-renamed.test.sh"
  fx661_lock
  expect_only "$d/5-renamed.test.sh"
) || { echo "with a renamed test" >&2; exit 1; }

( fx_restore locked
  fx_lock --amend "a test is wrong"
  expect_status 0
  rm "$WORK/$d/5-more.test.sh"
  fx661_lock
  [ "$(cat "$FX/only")" = "<unset>" ] || fail "FACTORY_ONLY_TESTS was: $(cat "$FX/only")"
) || { echo "with a deleted test" >&2; exit 1; }
exit 0
