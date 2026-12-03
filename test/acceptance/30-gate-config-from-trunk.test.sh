#!/usr/bin/env bash
# #30: Given a trunk with AUTO_MERGE=off, and a PR that sets AUTO_MERGE=on, when the gate runs, then it exits 2
# with "- AUTO_MERGE is off".
source "$(dirname "$0")/../lib/factory.sh"
fx_repo main off
fx_pr 5 9
g switch -q "$BRANCH"
sed 's/^AUTO_MERGE=.*/AUTO_MERGE=on/' "$WORK/.factory/config" > "$FX/config"
grep -qx 'AUTO_MERGE=on' "$FX/config" || fail "couldn't set AUTO_MERGE=on"
fx_pr_change 5 9 .factory/config "$(cat "$FX/config")"
fx_gate 9 --dry-run
expect_status 2
expect_line "- AUTO_MERGE is off"
