#!/usr/bin/env bash
# #174: Given this repo's .factory/bans and a tracked shell script that holds the third line that criterion 2 names
# ($L_SRC), then bans.sh prints a line for it whose fix names eval "$(...)". The same for a dot in place of $SRC,
# and anywhere on a line, in a comment too.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/174-lib.sh"
expect_found src 'eval "$(' -- "$L_SRC" ". ${PS}cmd)" "  $SRC ${PS}printf x)" "true && $SRC  ${PS}cmd)" \
  "if $SRC ${PS}cmd); then :; fi" "x=\`. ${PS}cmd)\`" "# not $SRC ${PS}cmd)"
exit 0
