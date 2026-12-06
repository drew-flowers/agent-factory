#!/usr/bin/env bash
# #210: Given skills/shape/SKILL.md, then it doesn't have the words "recommending nothing".
# In any case, with any white space or line break between the words, anywhere in the file.
source "$(dirname "$0")/../lib/factory.sh"
skill="$ROOT/skills/shape/SKILL.md"
[ -f "$skill" ] || fail "no $skill"
if tr -d '\r' <"$skill" | tr -s '[:space:]' ' ' | grep -qi 'recommending nothing'; then
  fail "skills/shape/SKILL.md still has the words \"recommending nothing\""
fi
exit 0
