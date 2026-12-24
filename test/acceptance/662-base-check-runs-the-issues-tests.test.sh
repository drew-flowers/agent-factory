#!/usr/bin/env bash
# #662: Given the usual PR, base-check.sh main 5 runs only its test, on the files of the commit of main that the PR
# started from, prints the check's output and exits 1. Given a test that also passes there, it exits 0.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/326-lib.sh"
source "$(dirname "$0")/662-lib.sh"

usual_pr
base_check main 5
expect_status 1
expect_ran test/acceptance/5.test.sh
grep -qxF 'FAIL test/acceptance/5.test.sh' "$FX/stdout" || fail "the check's output isn't printed"
grep -qxF 'CHECK FAILED' "$FX/stdout" || fail "the check's output isn't printed"

# The same PR, except that its test also passes on the base.
( rm -rf "${FX:?}"/*.git "$WORK"
  base_repo
  fx_issue_branch 5 main
  rec_line test/acceptance/5.test.sh test/acceptance/5.test.sh
  fx_commit_here "Add acceptance tests for #5"
  fx_lock_ref tag acceptance/5
  finish_pr
  base_check main 5
  expect_status 0
  expect_ran test/acceptance/5.test.sh
) || exit 1
exit 0
