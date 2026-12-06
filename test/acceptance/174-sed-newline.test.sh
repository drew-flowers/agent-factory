#!/usr/bin/env bash
# #174: Given this repo's .factory/bans and a tracked shell script that holds sed 's/a/\n/' f, then bans.sh prints a
# line for it whose fix names awk. The same with a flag, options, double quotes, a second script and another
# delimiter.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/174-lib.sh"
expect_found sedn "awk" -- "$L_SEDN" "$SED ${Q}s/a/\\n/g${Q} f" "x | $SED -E \"s/(a)/\\1\\n/\"" \
  "$SED -e ${Q}s/x/y/${Q} -e ${Q}s|a|\\n|${Q} f" "$SED ${Q}s/\\./.\\n/${Q} f"
exit 0
