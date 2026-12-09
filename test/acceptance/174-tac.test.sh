#!/usr/bin/env bash
# #174: Given this repo's .factory/bans and a tracked shell script that holds the second line that criterion 2 names
# ($L_TAC), then bans.sh prints a line for it whose fix names awk and sort -r. The same anywhere on a line, in a
# comment too.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/174-lib.sh"
expect_found tc "awk" "sort -r" -- "$L_TAC" "cat f | $TC" "x=\$($TC f)" "  $TC f > g" "if true; then $TC f; fi" \
  "if $TC f >/dev/null; then :; fi" "elif $TC f; then :" "until $TC f; do :; done" "x=\`$TC f\`" "time $TC f" \
  "env $TC f" "nohup $TC f" "sudo $TC f" "# macOS has no $TC" "echo \"pseudo $TC\""
exit 0
