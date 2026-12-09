# shellcheck shell=bash
# For the #211 tests: the headings of skills/shape/templates/spec.md and the line below each one.
# "Has the heading": a line that is exactly the heading. "The line below": the first line after the heading that
# isn't blank, which must not be a heading itself. Source test/lib/factory.sh first.
SPEC="$ROOT/skills/shape/templates/spec.md"
[ -r "$SPEC" ] || fail "can't read $SPEC"

# heading_at <heading>: the number of the one line of spec.md that is exactly <heading>. Fails when there's none,
# or more than one.
heading_at() {
  local n
  n="$(grep -nxF -- "$1" "$SPEC" | cut -d: -f1)"
  [ -n "$n" ] || fail "spec.md has no heading: $1"
  [ "$(printf '%s\n' "$n" | wc -l | tr -d ' ')" = 1 ] || fail "spec.md has the heading more than once: $1"
  printf '%s\n' "$n"
}

# line_below <heading>: the first line after <heading> that isn't blank. Fails when there's none, or it's a
# heading.
line_below() {
  local n line
  n="$(heading_at "$1")" || exit 1
  line="$(tail -n +"$((n + 1))" "$SPEC" | grep -v -m1 -E '^[[:space:]]*$')"
  [ -n "$line" ] || fail "spec.md has no line below: $1"
  case "$line" in
    '#'*) fail "the line below $1 is a heading: $line" ;;
  esac
  printf '%s\n' "$line"
}
