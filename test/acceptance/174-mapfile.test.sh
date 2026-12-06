#!/usr/bin/env bash
# #174: Given this repo's .factory/bans and a tracked shell script that holds `mapfile -t a`, then bans.sh prints a
# line for it whose fix names a while read loop. The same in other places a command can start, and for readarray.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/174-lib.sh"
expect_found mf "while" "read" -- "$L_MF" "  $MF -t a < f" "true && $MF -t a < f" "while true; do $MF -t a; done" \
  "x | { $MF -t a; }" "readarray -t a < f"
exit 0
