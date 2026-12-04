#!/usr/bin/env bash
# #93: Given each file in docs/specs, then it has the headings "## Intent", "## Behaviour" and "## Out of scope".
# Given each file in docs/adrs, named NNNN-<slug>.md, then it has the headings "## Context", "## Decision",
# "## Options rejected", "## Consequences" and "## Status". The numbers start at 0001 and have no gaps.
# Given any file in docs/specs or docs/adrs, then no line starts with ">".
# Files whose names start with a dot, such as .gitkeep, aren't specs or ADRs. "Has the heading": a line that is
# exactly the heading. <slug> is lowercase letters, digits and hyphens. "Starts with >": after any spaces.
source "$(dirname "$0")/../lib/factory.sh"
specs=0
for f in "$ROOT"/docs/specs/*; do
  [ -f "$f" ] || continue; case "$(basename "$f")" in .*) continue ;; esac
  specs=$((specs + 1))
  for h in "## Intent" "## Behaviour" "## Out of scope"; do
    grep -qxF "$h" "$f" || fail "$(basename "$f") has no heading: $h"
  done
  ! grep -qE '^[[:space:]]*>' "$f" || fail "$(basename "$f") has a line that starts with >"
done
[ "$specs" -gt 0 ] || fail "docs/specs has no specs"
want=1
for f in "$ROOT"/docs/adrs/*; do
  [ -f "$f" ] || continue; name="$(basename "$f")"; case "$name" in .*) continue ;; esac
  [[ "$name" =~ ^([0-9]{4})-[a-z0-9-]+\.md$ ]] || fail "$name isn't named NNNN-<slug>.md"
  [ "$((10#${BASH_REMATCH[1]}))" = "$want" ] || fail "$name: expected the number $(printf '%04d' "$want")"
  want=$((want + 1))
  for h in "## Context" "## Decision" "## Options rejected" "## Consequences" "## Status"; do
    grep -qxF "$h" "$f" || fail "$name has no heading: $h"
  done
  ! grep -qE '^[[:space:]]*>' "$f" || fail "$name has a line that starts with >"
done
[ "$want" -gt 1 ] || fail "docs/adrs has no ADRs"
exit 0
