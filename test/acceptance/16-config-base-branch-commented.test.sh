#!/usr/bin/env bash
# #16: Given setup.sh runs in a new repo, then .factory/config has a line for BASE_BRANCH that is a comment.
# A shell that sources the file has no BASE_BRANCH set. The line for BASE_BRANCH is a commented-out setting.
source "$(dirname "$0")/../lib/factory.sh"
fx_new_repo
fx_setup
expect_status 0
cfg="$WORK/.factory/config"
[ -f "$cfg" ] || fail "setup.sh made no .factory/config"
grep -qE '^[[:space:]]*#[[:space:]]*BASE_BRANCH=' "$cfg" || fail "no comment line for BASE_BRANCH in .factory/config"
env -u BASE_BRANCH bash -c 'source "$1" >/dev/null 2>&1; [ -z "${BASE_BRANCH+set}" ]' _ "$cfg" \
  || fail "sourcing .factory/config sets BASE_BRANCH"
