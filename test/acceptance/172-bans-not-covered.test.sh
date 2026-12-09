#!/usr/bin/env bash
# #172: Given the same ban, when the only match is in a tracked a.py, or in a file that git doesn't track, then
# bans.sh prints nothing and exits 0.
# "A file that git doesn't track": a new .sh file that isn't added, and one that .gitignore ignores. A tracked .sh
# file without the banned text is there too.
for where in py untracked ignored; do
  ( source "$(dirname "$0")/../lib/factory.sh"
    source "$(dirname "$0")/172-lib.sh"
    fx_bans_repo
    fx_bans "$BAN_MF"
    fx_tracked b.sh '#!/usr/bin/env bash' 'echo fine'
    case "$where" in
      py) fx_tracked a.py "$MF -t x" ;;
      untracked) fx_file a.sh "$MF -t x" ;;
      ignored) fx_tracked .gitignore 'out/'; fx_file out/a.sh "$MF -t x" ;;
    esac
    fx_bans_run
    expect_status 0
    [ ! -s "$OUT.stdout" ] || fail "bans.sh printed something"
  ) || { echo "with the match in: $where" >&2; exit 1; }
done
exit 0
