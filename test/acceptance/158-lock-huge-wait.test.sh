#!/usr/bin/env bash
# shellcheck disable=SC2034 # expect_status, from the sourced library, reads STATUS.
# #158: Given FACTORY_LOCK_WAIT with more than 9 digits, when lock-tests.sh waits for the lock tag and the tag comes
# after 2 polls, then it locks as usual.
# The values are those of 158-lib.sh. A poll is one look on origin for the tag acceptance/5: the tag comes just
# before the third. lock-tests.sh's own sleep runs, so a wait that wrapped to 1 second, or to a negative number,
# gives up before the third poll. "Locks as usual": it exits 0, prints locked: acceptance/5, and warns of nothing.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/116-lib.sh"
source "$(dirname "$0")/158-lib.sh"
for v in "${HUGE[@]}"; do
  lock_repo
  tag_after_polls 3
  PATH="$FX/158-git:$PATH" FACTORY_LOCK_WAIT="$v" fx_lock
  expect_status 0
  expect_line "locked: acceptance/5"
  grep -qi warn "$OUT" && fail "with FACTORY_LOCK_WAIT=$v, lock-tests.sh warned though the tag came"
  [ "$(tag_polls)" = 3 ] || fail "with FACTORY_LOCK_WAIT=$v, expected 3 polls, got $(tag_polls)"
done
exit 0
