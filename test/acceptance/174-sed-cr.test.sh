#!/usr/bin/env bash
# #174: Given this repo's .factory/bans and a tracked shell script that holds the fourth line that criterion 2
# names ($L_SEDR), then bans.sh prints a line for it whose fix names $'s/\r$//' or tr -d '\r'. The same with
# options, double quotes, a second script, in a pipe, and anywhere on a line, in a comment too.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/174-lib.sh"
expect_found sedr "\$${Q}s/\\r\$//${Q} OR tr -d ${Q}\\r${Q}" -- "$L_SEDR" "cat f | $SED -e ${Q}s/\\r\$//${Q}" \
  "x=\$($SED \"s/\\r//g\" f)" "$SED -n -e ${Q}p${Q} -e ${Q}s/\$/\\r/${Q} f" "if $SED ${Q}s/\\r//${Q} f; then :; fi" \
  "x=\`$SED ${Q}s/\\r//${Q} f\`" "$SED --expression=${Q}s/\\r//${Q} f" "$SED \"s/\\\\r//\" f" \
  "# not $SED ${Q}s/\\r//${Q}"
exit 0
