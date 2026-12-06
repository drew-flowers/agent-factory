#!/usr/bin/env bash
# #172: Given a repo that already has .factory/rules/bans.sh and .factory/bans, when setup.sh runs, then neither
# file changes.
# "Changes": its bytes, or whether it's executable. With other content in both, and with both empty and the rule
# not executable.
for content in mine empty; do
  ( source "$(dirname "$0")/../lib/factory.sh"
    fx_new_repo
    mkdir -p "$WORK/.factory/rules"
    if [ "$content" = mine ]; then
      printf '#!/bin/sh\necho my rule\n' > "$WORK/.factory/rules/bans.sh"
      chmod +x "$WORK/.factory/rules/bans.sh"
      printf 'ban: x\nin: y\nuse: z\n' > "$WORK/.factory/bans"
    else
      : > "$WORK/.factory/rules/bans.sh"
      chmod -x "$WORK/.factory/rules/bans.sh"
      : > "$WORK/.factory/bans"
    fi
    cp -p "$WORK/.factory/rules/bans.sh" "$FX/rule.before"
    cp -p "$WORK/.factory/bans" "$FX/bans.before"
    fx_setup
    expect_status 0
    cmp -s "$FX/rule.before" "$WORK/.factory/rules/bans.sh" || fail "setup.sh changed .factory/rules/bans.sh"
    cmp -s "$FX/bans.before" "$WORK/.factory/bans" || fail "setup.sh changed .factory/bans"
    if [ "$content" = mine ]; then
      [ -x "$WORK/.factory/rules/bans.sh" ] || fail "setup.sh made .factory/rules/bans.sh not executable"
    else
      [ ! -x "$WORK/.factory/rules/bans.sh" ] || fail "setup.sh made .factory/rules/bans.sh executable"
    fi
  ) || { echo "with content: $content" >&2; exit 1; }
done
exit 0
