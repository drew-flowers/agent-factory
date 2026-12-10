#!/usr/bin/env bash
# #180: While lock-tests.sh --amend has the tests open, the test-lock hook allows writes to the locked tests.
# The marker that --amend leaves is the one the hook reads, in the checkout's git folder.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/180-lib.sh"
source "$(dirname "$0")/33-lib.sh"
fx180_locked
row 2 Write "test/acceptance/5.test.sh"
run_rows
amend_marker
row 0 Write "test/acceptance/5.test.sh"
row 0 Edit "$WORK/test/acceptance/5.test.sh"
row 0 Bash "rm test/acceptance/5.test.sh"
row 0 Bash "echo x > test/acceptance/5.test.sh"
row 0 Bash "sed -i s/a/b/ test/acceptance/5.test.sh"
run_rows
exit 0
