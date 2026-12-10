#!/usr/bin/env bash
# shellcheck disable=SC2034 # expect_status, from the sourced library, reads STATUS.
# #321: Given a new repo, when setup.sh runs, then .factory/config has no MAX_LINES line and no IGNORE_SIZE line.
source "$(dirname "$0")/../lib/factory.sh"
fx_new_repo
fx_setup
expect_status 0
[ -f "$WORK/.factory/config" ] || fail "setup.sh didn't write .factory/config"
! grep -nE 'MAX_LINES|IGNORE_SIZE' "$WORK/.factory/config" \
  || fail ".factory/config still has a MAX_LINES or IGNORE_SIZE line"
exit 0
