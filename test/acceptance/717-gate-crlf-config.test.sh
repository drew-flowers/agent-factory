#!/usr/bin/env bash
# shellcheck disable=SC2034 # expect_status, from the sourced library, reads STATUS.
# #717, criterion 5: given a trunk whose .factory/config has CRLF line ends, when the gate runs, then it merges the
# PR, as it does with LF line ends. AUTO_MERGE is on, and the PR is risk:low and ready.
source "$(dirname "$0")/../lib/factory.sh"
fx_repo main on
fx_on main
sed $'s/$/\r/' "$WORK/.factory/config" > "$FX/config.crlf"
cp "$FX/config.crlf" "$WORK/.factory/config"
fx_commit main "CRLF config"
git -C "$ORIGIN" show main:.factory/config | grep -q $'^AUTO_MERGE=on\r$' || fail "setup: the trunk's config has no CRLF"
fx_pr 5 9
fx_gate 9
expect_status 0
expect_line "GATE: MERGED into main"
state_is '.pulls["9"].merged == true'
exit 0
