#!/usr/bin/env bash
# #174: Given this repo's .factory/bans and a tracked shell script that holds the first line that criterion 2 names
# ($L_MF), then bans.sh prints a line for it whose fix names a while read loop. The same anywhere on a line, in a
# comment too, and for the other builtin ($RA) that bash 3.2 lacks.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/174-lib.sh"
expect_found mf "while" "read" -- "$L_MF" "  $MF -t a < f" "true && $MF -t a < f" "while true; do $MF -t a; done" \
  "x | { $MF -t a; }" "$RA -t a < f" "while $MF -t a; do :; done" "if $MF -t a < f; then :; fi" \
  "x=\`$MF -t a\`" "# bash 3.2 has no $MF" "echo \"$MF\""
exit 0
