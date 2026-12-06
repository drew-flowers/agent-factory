#!/usr/bin/env bash
# #211: Given skills/shape/templates/spec.md, then the line below "### Derived from the core" says that it lists
# each invariant and parameter, with its reasoning.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/211-lib.sh"
line="$(line_below "### Derived from the core")" || exit 1
for w in invariant parameter reasoning; do
  printf '%s\n' "$line" | grep -qiF -- "$w" \
    || fail "the line below ### Derived from the core doesn't name each $w: $line"
done
exit 0
