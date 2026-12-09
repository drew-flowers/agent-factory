#!/usr/bin/env bash
# #172: Given a new repo, when setup.sh runs, then the repo has an executable .factory/rules/bans.sh that is the
# same as skills/shape/templates/rules/bans.sh, and an empty .factory/bans.
# "Empty": no bytes.
source "$(dirname "$0")/../lib/factory.sh"
fx_new_repo
fx_setup
expect_status 0
[ -f "$WORK/.factory/rules/bans.sh" ] || fail "setup.sh didn't add .factory/rules/bans.sh"
[ -x "$WORK/.factory/rules/bans.sh" ] || fail ".factory/rules/bans.sh isn't executable"
cmp -s "$WORK/.factory/rules/bans.sh" "$ROOT/skills/shape/templates/rules/bans.sh" \
  || fail ".factory/rules/bans.sh isn't the same as skills/shape/templates/rules/bans.sh"
[ -f "$WORK/.factory/bans" ] || fail "setup.sh didn't add .factory/bans"
[ ! -s "$WORK/.factory/bans" ] || fail ".factory/bans isn't empty"
exit 0
