#!/usr/bin/env bash
# #96: Given the criteria section of skills/shape/SKILL.md, then it covers criteria that must hold for every possible
# input, such as every shell command. It says that such a criterion names the inputs it covers, and the rest go
# under Out of scope.
# "The criteria section" is the "## Acceptance criteria" section outside fenced blocks. "Covers" and "says": a
# sentence of it (split at ". " and line ends) has "every" and "input"; a sentence says "names the inputs" (or
# "name the inputs"); and that sentence, or the one after it, names "Out of scope".
source "$(dirname "$0")/../lib/factory.sh"
f="$ROOT/skills/shape/SKILL.md"
sec="$(awk '/^```/{fence=!fence; next} !fence && /^## /{s=($0 == "## Acceptance criteria"); next} !fence && s' "$f")"
[ -n "$sec" ] || fail "no ## Acceptance criteria section outside fenced blocks"
sentences="$(tr '\n' ' ' <<<"$sec" | awk '{ gsub(/\. /, ".\n"); print }')"
grep -i 'every' <<<"$sentences" | grep -qi 'input' || fail "the criteria section doesn't cover criteria over every possible input"
grep -qiE 'names? the inputs' <<<"$sentences" || fail "the criteria section doesn't say such a criterion names the inputs it covers"
grep -iE -A1 'names? the inputs' <<<"$sentences" | grep -qF 'Out of scope' \
  || fail "the criteria section doesn't say the other inputs go under Out of scope"
exit 0
