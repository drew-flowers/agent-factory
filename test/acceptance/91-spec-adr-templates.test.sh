#!/usr/bin/env bash
# #91: Given skills/shape/templates/spec.md, then it has the headings "## Intent", "## Behaviour" and
# "## Out of scope".
# Given skills/shape/templates/adr.md, then it has the headings "## Context", "## Decision", "## Options rejected",
# "## Consequences" and "## Status".
# "Has the heading": a line that is exactly the heading.
source "$(dirname "$0")/../lib/factory.sh"
T="$ROOT/skills/shape/templates"
for h in "## Intent" "## Behaviour" "## Out of scope"; do
  grep -qxF "$h" "$T/spec.md" 2>/dev/null || fail "spec.md has no heading: $h"
done
for h in "## Context" "## Decision" "## Options rejected" "## Consequences" "## Status"; do
  grep -qxF "$h" "$T/adr.md" 2>/dev/null || fail "adr.md has no heading: $h"
done
exit 0
