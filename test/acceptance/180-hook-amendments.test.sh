#!/usr/bin/env bash
# #180: The locked tests that the test-lock hook guards are the files in ACCEPTANCE_DIR at the issue's lock tag and
# its amendment tags, acceptance/<N>.<k>.
# - A test that only an amendment added is locked.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/180-lib.sh"
source "$(dirname "$0")/33-lib.sh"
fx180_locked
fx_write_test 5-b 'exit 0'
fx_commit_here "Amend the tests"
g tag -a acceptance/5.1 -m acceptance/5.1
fx_write_test 50 'exit 0'
fx_commit_here "Tests of another issue"
g tag -a acceptance/50 -m acceptance/50
fx_write_test 5-new 'exit 0'
row 2 Write "test/acceptance/5.test.sh"
row 2 Write "test/acceptance/5-b.test.sh"
run_rows
exit 0
