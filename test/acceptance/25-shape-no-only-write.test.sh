#!/usr/bin/env bash
# #25: Given skills/shape/SKILL.md, no line contains the words "the only write to GitHub before step 7".
# Case and the spaces between the words don't matter.
source "$(dirname "$0")/../lib/factory.sh"
skill="$ROOT/skills/shape/SKILL.md"
[ -f "$skill" ] || fail "no $skill"
if tr -s '[:space:]' ' ' < "$skill" | grep -qi 'the only write to GitHub before step 7'; then
  fail "SKILL.md still says it's the only write to GitHub before step 7"
fi
true
