#!/usr/bin/env bash
# #23: Given a PR that changes a file in acceptance/<N>, when the gate runs, then it exits 1 with the line
# "- locked test changed: <file>". Here a lock branch, not a tag, locks the tests.
source "$(dirname "$0")/../lib/factory.sh"
fx_repo main on
FX_LOCK=branch fx_pr 5 9
fx_pr_change 5 9 test/acceptance/5.test.sh 'exit 0 # weakened'
fx_gate 9 --dry-run
expect_status 1
expect_line "- locked test changed: test/acceptance/5.test.sh"
