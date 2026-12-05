#!/usr/bin/env bash
# #131: Given H1, when H2 is H1 rebased onto a base commit that changes only files that the PR doesn't change,
# then the gate carries the verdict over: it prints "verdict carried from <H1>", and uses H1's verdict for H2.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/131-lib.sh"
fx_repo main on
stanzas 3 > "$WORK/users.conf"
h1 users.conf 3 'admin = yes'
# The base changes README.md, a file of main's that the PR doesn't change.
moved_base README.md 1 'a newer product'
h2
git -C "$WORK" merge-base --is-ancestor "$OLD_HEAD" "$NEW_HEAD" && fail "setup: the rebase didn't rewrite H1"
git -C "$WORK" diff --quiet "$OLD_HEAD" "$NEW_HEAD" -- users.conf test || fail "setup: the rebase changed the PR's files"
git -C "$WORK" diff --quiet "$OLD_HEAD" "$NEW_HEAD" -- README.md && fail "setup: the base didn't change README.md"

fx_gate 9 --dry-run
expect_line "verdict carried from $OLD_HEAD: same patch"
expect_status 0
expect_line "GATE: WOULD MERGE into main"

fx_gate 9
expect_line "verdict carried from $OLD_HEAD: same patch"
expect_status 0
state_is '.pulls["9"].merged == true'
exit 0
