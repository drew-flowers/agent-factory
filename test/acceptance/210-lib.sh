# shellcheck shell=bash
# For the #210 tests of /shape's text. Source it after test/lib/factory.sh.
# "The Workflow" is the "## Workflow" section of skills/shape/SKILL.md, up to the next "## " heading. The tests read
# it with carriage returns dropped, emphasis marks (*) and backticks removed, and each run of white space made one
# space. A pattern matches in any case.

# SHAPE: the file under test.
SHAPE="$ROOT/skills/shape/SKILL.md"
[ -f "$SHAPE" ] || fail "no $SHAPE"

# workflow: print the Workflow's lines.
workflow() {
  tr -d '\r' <"$SHAPE" | awk '$0 == "## Workflow" { on = 1; next } on && /^## / { exit } on { print }'
}

# paragraphs: print the Workflow, one paragraph or list item to a line, its lines joined. A nested list item is a
# unit of its own.
paragraphs() {
  workflow | tr -d '*`' | awk '
    /^[[:space:]]*$/ { if (p != "") print p; p = ""; next }
    /^[[:space:]]*([-+]|[0-9]+\.)[[:space:]]/ { if (p != "") print p; sub(/^[[:space:]]+/, ""); p = $0; next }
    { sub(/^[[:space:]]+/, ""); p = (p == "" ? $0 : p " " $0) }
    END { if (p != "") print p }' | sed -E 's/[[:space:]]+/ /g'
}

# sentences: print the Workflow, one sentence to a line: its paragraphs, split after ". ", "? " and "! ".
sentences() { paragraphs | awk '{ gsub(/[.?!] /, "&\n"); print }'; }

# said [-p] <what> <pattern>...: some sentence of the Workflow, or with -p some paragraph, matches every grep -iE
# <pattern>, or the test fails with "shape's Workflow doesn't say <what>".
said() {
  local unit=sentences what s
  [ "$1" != -p ] || { unit=paragraphs; shift; }
  what="$1"
  shift
  s="$($unit)"
  while [ "$#" -gt 0 ]; do
    s="$(grep -iE -- "$1" <<<"$s")"
    shift
  done
  [ -n "$s" ] || fail "shape's Workflow doesn't say $what"
}
