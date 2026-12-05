#!/usr/bin/env bash
# #109: Given the list of the owner's quoted words in skills/ste/SKILL.md, then it names the owner's words in LAB.md
# and in a queue issue. It also names the symptom in a bug's goal.
# "The list": the list item of skills/ste/SKILL.md that starts with "**The owner's quoted words", with its
# continuation lines. "Names": it has LAB.md, "queue issue", "symptom" and "bug's goal", in any case and across
# line breaks.
source "$(dirname "$0")/../lib/factory.sh"
f="$ROOT/skills/ste/SKILL.md"
[ -f "$f" ] || fail "no skills/ste/SKILL.md"
item="$(tr -d '\r' <"$f" | awk '
  /^[ \t]*[-*+][ \t]+\*\*The owner.s quoted words/ { on = 1; it = $0; next }
  on && (/^[ \t]*$/ || /^[ \t]*[-*+][ \t]/ || /^[^ \t]/) { print it; on = 0; exit }
  on { it = it " " $0 }
  END { if (on) print it }')"
[ -n "$item" ] || fail "skills/ste/SKILL.md has no list item for the owner's quoted words"
grep -qF 'LAB.md' <<<"$item" || fail "the owner's quoted words don't name LAB.md: $item"
grep -qiE 'queue[[:space:]]+issue' <<<"$item" || fail "the owner's quoted words don't name a queue issue: $item"
grep -qiE 'symptom' <<<"$item" || fail "the owner's quoted words don't name the symptom: $item"
grep -qiE "bug(’|')s[[:space:]]+goal" <<<"$item" || fail "the owner's quoted words don't name a bug's goal: $item"
exit 0
