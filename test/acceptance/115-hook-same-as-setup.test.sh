#!/usr/bin/env bash
# shellcheck disable=SC2034 # expect_status, from the sourced library, reads STATUS.
# #115: Given this repo's .claude/hooks/lock-acceptance.sh and the copy that setup.sh installs, then the two files
# are the same.
source "$(dirname "$0")/../lib/factory.sh"
fx_new_repo
fx_setup
expect_status 0
installed="$WORK/.claude/hooks/lock-acceptance.sh"
[ -f "$installed" ] || fail "setup.sh didn't install .claude/hooks/lock-acceptance.sh"
cmp -s "$ROOT/.claude/hooks/lock-acceptance.sh" "$installed" \
  || fail "this repo's .claude/hooks/lock-acceptance.sh differs from the copy setup.sh installs"
exit 0
