#!/usr/bin/env bash
# #172: Given an empty .factory/bans, or no .factory/bans, then bans.sh prints nothing and exits 0.
# Empty: no bytes, or only blank lines. "No .factory/bans": no file, and no .factory folder either. A tracked file
# holds text that the first criterion's ban would match.
for list in none-file none-folder empty blank-lines; do
  ( source "$(dirname "$0")/../lib/factory.sh"
    source "$(dirname "$0")/172-lib.sh"
    fx_bans_repo
    fx_tracked a.sh "$MF -t x"
    case "$list" in
      none-file) ;;
      none-folder) rmdir "$WORK/.factory" ;;
      empty) : > "$WORK/.factory/bans" ;;
      blank-lines) printf '\n\n\n' > "$WORK/.factory/bans" ;;
    esac
    fx_bans_run
    expect_status 0
    [ ! -s "$OUT.stdout" ] || fail "bans.sh printed something"
  ) || { echo "with .factory/bans: $list" >&2; exit 1; }
done
exit 0
