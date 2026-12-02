#!/usr/bin/env bash
# #25: Given skills/shape/SKILL.md, no line contains design-draft.
source "$(dirname "$0")/../lib/factory.sh"
skill="$ROOT/skills/shape/SKILL.md"
[ -f "$skill" ] || fail "no $skill"
if grep -n 'design-draft' "$skill"; then fail "SKILL.md still names design-draft"; fi
true
