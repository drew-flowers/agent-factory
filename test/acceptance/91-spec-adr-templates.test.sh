#!/usr/bin/env bash
# #91, #211: The headings of the spec and ADR templates.
# #91: Given skills/shape/templates/spec.md, then it has the headings "## Intent", "## Behaviour" and
# "## Out of scope". Given skills/shape/templates/adr.md, then it has the headings "## Context", "## Decision",
# "## Options rejected", "## Consequences" and "## Status". "Has the heading": a line that is exactly the heading.
# #211: Given skills/shape/templates/spec.md, then it has the headings "### Core" and "### Derived from the core",
# in that order, below "## Intent" and above "## Behaviour". The line below "### Core" says that it holds one or two
# sentences with the quantity that matters. The line below "### Derived from the core" says that it lists each
# invariant and parameter, with its reasoning. 211-lib.sh says what "the line below" is.
source "$(dirname "$0")/../lib/factory.sh"
T="$ROOT/skills/shape/templates"
for h in "## Intent" "## Behaviour" "## Out of scope"; do
  grep -qxF "$h" "$T/spec.md" 2>/dev/null || fail "spec.md has no heading: $h"
done
for h in "## Context" "## Decision" "## Options rejected" "## Consequences" "## Status"; do
  grep -qxF "$h" "$T/adr.md" 2>/dev/null || fail "adr.md has no heading: $h"
done

source "$(dirname "$0")/211-lib.sh"
intent="$(heading_at "## Intent")" || exit 1
core="$(heading_at "### Core")" || exit 1
derived="$(heading_at "### Derived from the core")" || exit 1
behaviour="$(heading_at "## Behaviour")" || exit 1
[ "$intent" -lt "$core" ] || fail "### Core isn't below ## Intent"
[ "$core" -lt "$derived" ] || fail "### Derived from the core isn't below ### Core"
[ "$derived" -lt "$behaviour" ] || fail "### Derived from the core isn't above ## Behaviour"

line="$(line_below "### Core")" || exit 1
printf '%s\n' "$line" | grep -qiE '(one|1) or (two|2) sentences' \
  || fail "the line below ### Core doesn't say one or two sentences: $line"
printf '%s\n' "$line" | grep -qiE 'quantity that matters' \
  || fail "the line below ### Core doesn't name the quantity that matters: $line"

line="$(line_below "### Derived from the core")" || exit 1
for w in invariant parameter reasoning; do
  printf '%s\n' "$line" | grep -qiF -- "$w" \
    || fail "the line below ### Derived from the core doesn't name each $w: $line"
done
exit 0
