#!/usr/bin/env bash
# #174: Given this repo's .factory/bans and a tracked shell script that holds the fifth line that criterion 2
# names ($L_SEDN), then bans.sh prints a line for it whose fix names awk. The same with a flag, options, double
# quotes, a second script, other delimiters, and anywhere on a line, in a comment too.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/174-lib.sh"
expect_found sedn "awk" -- "$L_SEDN" "$SED ${Q}s/a/\\n/g${Q} f" "x | $SED -E \"s/(a)/\\1\\n/\"" \
  "$SED -e ${Q}s/x/y/${Q} -e ${Q}s|a|\\n|${Q} f" "$SED ${Q}s/\\./.\\n/${Q} f" "$SED -e ${Q}s@a@\\n@${Q} f" \
  "$SED ${Q}s:a:\\n:${Q} f" "$SED \"s/a/\\\\n/\" f" "if $SED ${Q}s/a/\\n/${Q} f; then :; fi" \
  "x=\`$SED ${Q}s!a!\\n!${Q} f\`" "$SED --expression=${Q}s/a/\\n/${Q} f" "# not $SED ${Q}s/a/\\n/${Q}"
exit 0
