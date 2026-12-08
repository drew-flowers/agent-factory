#!/usr/bin/env bash
# #218: Given skills/shape/SKILL.md and skills/bug/SKILL.md, then neither has a gh api command that writes: one with
# -X POST, -X PATCH, -X PUT, -X DELETE, or a -f or -F field without -X GET. Each names the scripts that replace them:
# /shape names queue.sh, issue.sh and milestone.sh, and /bug names issue.sh. A command may run over lines that end
# in a backslash.
source "$(dirname "$0")/../lib/factory.sh"
cd "$ROOT" || fail "cd $ROOT"
# commands <file>: print each line that holds "gh api", joined with the lines that continue it.
commands() {
  awk '
    { line = $0
      while (line ~ /\\[ \t]*$/ && (getline nxt) > 0) { sub(/\\[ \t]*$/, " ", line); line = line nxt }
      if (line ~ /gh[ \t]+api/) print line }' "$1"
}
for f in skills/shape/SKILL.md skills/bug/SKILL.md; do
  [ -f "$f" ] || fail "no $f"
  commands "$f" > "$FX/commands"
  # A write: the method, or a field. gh api sends a POST when it has a field and no -X.
  while IFS= read -r line; do
    if grep -qE -- '(-X|--method)[ =]*(GET|get)' <<< "$line"; then continue; fi
    if grep -qE -- '(-X|--method)[ =]*[A-Za-z]|[[:space:]](-f|-F|--field|--raw-field|--input)([[:space:]=]|$)' <<< "$line"; then
      fail "$f has a gh api command that writes: $line"
    fi
  done < "$FX/commands"
done
grep -q 'queue\.sh' skills/shape/SKILL.md || fail "skills/shape/SKILL.md doesn't name queue.sh"
grep -q 'issue\.sh' skills/shape/SKILL.md || fail "skills/shape/SKILL.md doesn't name issue.sh"
grep -q 'milestone\.sh' skills/shape/SKILL.md || fail "skills/shape/SKILL.md doesn't name milestone.sh"
grep -q 'issue\.sh' skills/bug/SKILL.md || fail "skills/bug/SKILL.md doesn't name issue.sh"
exit 0
