#!/usr/bin/env bash
# #180: While lock-tests.sh --amend has the tests open, the test-lock hook allows writes to the locked tests, and
# still blocks changes to the lock tags.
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
expect_hook 2 Bash "git tag -d acceptance/5"
expect_hook 2 Bash "git tag -f acceptance/5 HEAD"
expect_hook 2 Bash "git push origin :refs/tags/acceptance/5"
expect_hook 2 Bash "git push --force origin acceptance/5"
expect_hook 2 Bash "git update-ref -d refs/tags/acceptance/5"
exit 0
