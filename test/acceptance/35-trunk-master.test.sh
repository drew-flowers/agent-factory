#!/usr/bin/env bash
# #35: Given BASE_BRANCH=master on the default branch, when trunk.sh runs, then it prints master, also when
# .factory/config has Windows line ends. The default branch is main, so the setting decides the answer.
# On macOS, a sed script with \r in single quotes deletes a final r, so master reads as maste.
source "$(dirname "$0")/../lib/factory.sh"
for crlf in no yes; do
  ( source "$(dirname "$0")/../lib/factory.sh"
    fx_repo main
    fx_branch master main
    fx_config_line main 'BASE_BRANCH=master'
    if [ "$crlf" = yes ]; then
      fx_on main
      sed $'s/$/\r/' "$WORK/.factory/config" > "$WORK/.factory/config.tmp" && mv "$WORK/.factory/config.tmp" "$WORK/.factory/config"
      grep -q $'\r$' "$WORK/.factory/config" || fail "setup: the config has no CRLF line ends"
      fx_commit main "Use Windows line ends in the config"
    fi
    fx_trunk
    expect_trunk master ) || { echo "with Windows line ends: $crlf" >&2; exit 1; }
done
exit 0
