#!/usr/bin/env bash
# #121: Given a new head that is the old head after a rebase onto a base that moved in other files, when the gate
# runs, then it prints "verdict carried from <old head>: same patch". With --dry-run, a risk:low issue and
# AUTO_MERGE=on, it exits 0.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/121-lib.sh"
old_head
moved_base
new_head
git -C "$WORK" merge-base --is-ancestor "$OLD_HEAD" "$NEW_HEAD" && fail "setup: the rebase didn't rewrite the old head"

fx_gate 9 --dry-run
expect_line "verdict carried from $OLD_HEAD: same patch"
expect_status 0
expect_line "GATE: WOULD MERGE into main"

fx_gate 9
expect_line "verdict carried from $OLD_HEAD: same patch"
expect_status 0
state_is '.pulls["9"].merged == true'
