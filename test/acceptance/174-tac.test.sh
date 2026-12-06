#!/usr/bin/env bash
# #174: Given this repo's .factory/bans and a tracked shell script that holds `tac f`, then bans.sh prints a line for
# it whose fix names awk and sort -r. The same in other places a command can start.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/174-lib.sh"
expect_found tac "awk" "sort -r" -- "$L_TAC" "cat f | $TC" "x=\$($TC f)" "  $TC f > g" "if true; then $TC f; fi"
exit 0
