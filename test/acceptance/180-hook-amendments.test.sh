#!/usr/bin/env bash
# #180: The locked tests that the test-lock hook guards are the files in ACCEPTANCE_DIR at the issue's lock tag and
# its amendment tags, acceptance/<N>.<k>.
# - A test that only an amendment added is locked.
# - A file at another issue's lock tag, such as acceptance/50 for issue 5, isn't.
# - A file in ACCEPTANCE_DIR that no lock tag holds isn't.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/180-lib.sh"
fx180_locked
fx_write_test 5-b 'exit 0'
fx_commit_here "Amend the tests"
g tag -a acceptance/5.1 -m acceptance/5.1
fx_write_test 50 'exit 0'
fx_commit_here "Tests of another issue"
g tag -a acceptance/50 -m acceptance/50
fx_write_test 5-new 'exit 0'
expect_hook 2 Bash "rm test/acceptance/5.test.sh"
expect_hook 2 Bash "rm test/acceptance/5-b.test.sh"
expect_hook 2 Bash "echo x > test/acceptance/5-b.test.sh"
expect_hook 0 Bash "rm test/acceptance/50.test.sh"
expect_hook 0 Bash "rm test/acceptance/5-new.test.sh"
exit 0
