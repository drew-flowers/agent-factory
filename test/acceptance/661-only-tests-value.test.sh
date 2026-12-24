#!/usr/bin/env bash
# #661: For every lock for which lock-tests.sh runs its check, and that adds or changes a test file, the check sees
# FACTORY_ONLY_TESTS with exactly the test files that the lock adds or changes and that exist, one a line. When an
# amendment changes only a helper, the check sees it unset.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/661-lib.sh"
fx_repo main on
fx661_recording_check
fx_save every-file
fx_set main ACCEPTANCE_TESTS "'\\.test\\.sh\$'"
fx_on main
fx661_file test/acceptance/1.test.sh
fx_commit main "Add an earlier issue's test"
fx_issue_branch 5
fx_save branch

d=test/acceptance
tab="$d/5 a$(printf '\t')b.test.sh"
first=("$d/5.test.sh" "$d/5 space.test.sh" "$d/5\"quote.test.sh" "$d/5\\back.test.sh" "$tab")
write_first() {
  local f
  for f in "${first[@]}"; do fx661_file "$f"; done
  fx661_file "$d/5-lib.sh"
}

# A first lock, then amendments of it.
( write_first
  fx661_lock
  expect_only "${first[@]}"
  fx_save locked

  # An amendment that changes one test, adds one, deletes one, changes a helper, and leaves the rest.
  for how in staged committed; do
    ( fx_restore locked
      fx_lock --amend "the tests are wrong"
      expect_status 0
      fx661_file "$d/5.test.sh" 'exit 1'
      fx661_file "$d/5-added.test.sh"
      fx661_file "$d/5-lib.sh" ':'
      rm "$WORK/$d/5 space.test.sh"
      if [ "$how" = committed ]; then
        g add -A
        g commit -q -m "Amend acceptance tests for #5" -m "the tests are wrong"
      fi
      fx661_lock
      expect_only "$d/5.test.sh" "$d/5-added.test.sh"
    ) || { echo "with an amendment, $how" >&2; exit 1; }
  done

  fx_restore locked
  fx_lock --amend "the helper is wrong"
  expect_status 0
  fx661_file "$d/5-lib.sh" ':'
  fx661_lock
  [ "$(cat "$FX/only")" = "<unset>" ] || fail "with only a helper changed, FACTORY_ONLY_TESTS was: $(cat "$FX/only")"
) || { echo "with a first lock and its amendments" >&2; exit 1; }

# Tests already in a commit, alone or with code after it.
for after in nothing code; do
  ( fx_restore branch
    write_first
    fx_commit_here "Add acceptance tests for #5"
    if [ "$after" = code ]; then
      echo code > "$WORK/code.txt"
      fx_commit_here "Implement #5"
    fi
    fx661_lock
    expect_only "${first[@]}"
  ) || { echo "with a commit of tests and $after after it" >&2; exit 1; }
done

# With ACCEPTANCE_TESTS unset, each file in ACCEPTANCE_DIR is a test file.
( fx_restore every-file
  fx_issue_branch 5
  fx661_file "$d/5.test.sh"
  fx661_file "$d/5-lib.sh"
  fx661_lock
  expect_only "$d/5.test.sh" "$d/5-lib.sh"
) || { echo "with ACCEPTANCE_TESTS unset" >&2; exit 1; }
exit 0
