#!/usr/bin/env bash
# #180: While lock-tests.sh --amend has the tests open, the test-lock hook allows writes to the locked tests.
# The marker that --amend leaves is the one the hook reads, in the checkout's git folder.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/180-lib.sh"
fx180_locked
expect_hook 2 Write "test/acceptance/5.test.sh"
amend_marker
expect_hook 0 Write "test/acceptance/5.test.sh"
expect_hook 0 Edit "$WORK/test/acceptance/5.test.sh"
expect_hook 0 Bash "rm test/acceptance/5.test.sh"
expect_hook 0 Bash "echo x > test/acceptance/5.test.sh"
expect_hook 0 Bash "sed -i s/a/b/ test/acceptance/5.test.sh"
exit 0
