#!/usr/bin/env bash
# #131: Given H1, a head of PR 9 with a pass verdict, and H2, a later head whose patch against main is H1's with 3
# lines of context, when each changed file of H2 isn't the same as in H1, then the gate doesn't carry the verdict
# over. It refuses because H2 has no verdict (ADR 0020). The cases:
# - A file has two stanzas of the same lines, and H1 adds a line in the first stanza. H2 adds the same line in the
#   second stanza instead.
# - A file of identical lines, and an H1 that adds a line. H2 adds the same line 5 lines lower.
# - H2 is H1 rebased onto a base commit that changes a file that the PR also changes. That base change is 20 or
#   more lines away from the PR's change.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/131-lib.sh"
source "$(dirname "$0")/29-lib.sh"
fx_repo main on
keep repo

( use repo
  stanzas 3 > "$WORK/users.conf"
  # After "home = /srv": line 3 in the first stanza, line 8 in the second.
  h1 users.conf 3 'admin = yes'
  instead_of_h1
  add_line users.conf 8 'admin = yes'
  h2
  same_short_patch
  expect_no_carry
) || { echo "case: the same line in another stanza" >&2; exit 1; }

( use repo
  same_lines 30 > "$WORK/settings.conf"
  h1 settings.conf 10 'y = 2'
  instead_of_h1
  add_line settings.conf 15 'y = 2'
  h2
  same_short_patch
  expect_no_carry
) || { echo "case: the same line 5 lines lower" >&2; exit 1; }

( use repo
  same_lines 40 > "$WORK/settings.conf"
  # The PR adds a line after line 5. The base changes line 30: 25 lines away.
  h1 settings.conf 5 'y = 2'
  moved_base settings.conf 30 'z = 3'
  h2
  ! git -C "$WORK" merge-base --is-ancestor "$OLD_HEAD" "$NEW_HEAD" || fail "setup: the rebase didn't rewrite H1"
  git -C "$WORK" show "$NEW_HEAD:settings.conf" | grep -qx 'z = 3' || fail "setup: H2 lacks the base's change"
  same_short_patch
  expect_no_carry
) || { echo "case: a rebase onto a base that changes the PR's file" >&2; exit 1; }
exit 0
