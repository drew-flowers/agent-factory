# shellcheck shell=bash
# For the #182 tests of verify-pr's text. Source it after test/lib/factory.sh.

# VERIFY_PR: the file under test.
VERIFY_PR="$ROOT/skills/verify-pr/SKILL.md"

# paragraphs: print verify-pr's text, one paragraph or list item to a line, its lines joined. Carriage returns are
# dropped.
paragraphs() {
  tr -d '\r' <"$VERIFY_PR" | awk '
    /^[[:space:]]*$/ { if (p != "") print p; p = ""; next }
    /^[[:space:]]*([-*]|[0-9]+\.) / || /^[[:space:]]*```/ || /^#/ { if (p != "") print p; p = $0; next }
    { sub(/^[[:space:]]+/, ""); p = (p == "" ? $0 : p " " $0) }
    END { if (p != "") print p }'
}

# sentences: print verify-pr's text, one sentence to a line: its paragraphs, split at ". ".
sentences() { paragraphs | awk '{ gsub(/\. /, ".\n"); print }'; }

# said [-p] <what> <pattern>...: some sentence of verify-pr, or with -p some paragraph, matches every grep -iE
# <pattern>, or the test fails with "verify-pr doesn't say <what>".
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
  [ -n "$s" ] || fail "verify-pr doesn't say $what"
}
