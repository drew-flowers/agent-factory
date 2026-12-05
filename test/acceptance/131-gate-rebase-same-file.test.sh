#!/usr/bin/env bash
# #131: Given H1, when H2 is H1 rebased onto a base commit that changes a file that the PR also changes, then the
# gate doesn't carry the verdict over. That base change is 20 or more lines away from the PR's change.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/131-lib.sh"
fx_repo main on
same_lines 40 > "$WORK/settings.conf"
# The PR adds a line after line 5. The base changes line 30: 25 lines away.
h1 settings.conf 5 'y = 2'
moved_base settings.conf 30 'z = 3'
h2
git -C "$WORK" merge-base --is-ancestor "$OLD_HEAD" "$NEW_HEAD" && fail "setup: the rebase didn't rewrite H1"
git -C "$WORK" show "$NEW_HEAD:settings.conf" | grep -qx 'z = 3' || fail "setup: H2 lacks the base's change"
same_short_patch
expect_no_carry
exit 0
