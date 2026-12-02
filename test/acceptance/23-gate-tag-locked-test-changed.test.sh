#!/usr/bin/env bash
# #23: Given a lock tag acceptance/<N> and no lock branch, and a PR that changes a file in that tag, when the
# gate runs, then it exits 1 with "- locked test changed: <file>".
source "$(dirname "$0")/../lib/factory.sh"
fx_repo main on
FX_LOCK=tag fx_pr 5 9
git -C "$ORIGIN" rev-parse -q --verify refs/heads/acceptance/5 >/dev/null && fail "origin has a lock branch"
fx_pr_change 5 9 test/acceptance/5.test.sh 'exit 0 # weakened'
fx_gate 9 --dry-run
expect_status 1
expect_line "- locked test changed: test/acceptance/5.test.sh"
