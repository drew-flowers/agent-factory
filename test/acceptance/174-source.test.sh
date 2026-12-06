#!/usr/bin/env bash
# #174: Given this repo's .factory/bans and a tracked shell script that holds `source <(cmd)`, then bans.sh prints a
# line for it whose fix names eval "$(...)". The same for `. <(cmd)`, and in other places a command can start.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/174-lib.sh"
expect_found src 'eval "$(' -- "$L_SRC" ". <(cmd)" "  $SRC <(printf x)" "true && $SRC  <(cmd)"
exit 0
