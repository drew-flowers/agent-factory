#!/usr/bin/env bash
# #172: Given a block with no ban:, no in: or no use: line, or a ban: regex that grep -E can't read, then bans.sh
# exits 2 and names the line of .factory/bans where that block starts.
# The bad block is the second, after a good block that matches a tracked file and two blank lines, so it starts on
# line 6. "Names the line": the output, stdout or stderr, holds ".factory/bans:6".
for bad in no-ban no-in no-use paren bracket; do
  ( source "$(dirname "$0")/../lib/factory.sh"
    source "$(dirname "$0")/172-lib.sh"
    case "$bad" in
      no-ban) block="$(printf 'in: \\.py$\nuse: the logger')" ;;
      no-in) block="$(printf 'ban: \\bprint\\(\nuse: the logger')" ;;
      no-use) block="$(printf 'ban: \\bprint\\(\nin: \\.py$')" ;;
      paren) block="$(printf 'ban: print(\nin: \\.py$\nuse: the logger')" ;;
      bracket) block="$(printf 'ban: [a-\nin: \\.py$\nuse: the logger')" ;;
    esac
    fx_bans_repo
    fx_bans "$(printf '%s\n\n\n%s' "$BAN_MF" "$block")"
    fx_tracked a.sh "$MF -t x"
    fx_tracked b.py 'print(1)' 'a-z'
    fx_bans_run
    expect_status 2
    grep -Eq '\.factory/bans:6([^0-9]|$)' "$OUT" || fail "the output doesn't name .factory/bans:6"
  ) || { echo "with the bad block: $bad" >&2; exit 1; }
done
exit 0
