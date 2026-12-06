#!/usr/bin/env bash
# #117: "The roadmap test" is test/acceptance/93-roadmap.test.sh. "A milestone" is a numbered item whose title is in
# bold, such as "1. **The factory tests itself**".
# Given a roadmap whose first four milestones are "The factory tests itself", "Locks are tags", "No unproven pass"
# and "Specs live with the code", in that order, with any milestones after them, then the roadmap test passes.
# Given a roadmap that lacks one of those four titles, or has them in another order, then the roadmap test fails.
# Given a roadmap with a heading that contains "Later", then the roadmap test fails.
# The roadmap test reads the file that ROADMAP names. "Any milestones after them": none, the two of docs/roadmap.md
# today, and a new one. "Lacks one": each of the four removed in turn. "Another order": each pair of neighbours
# swapped, and a new milestone placed before the fourth. "Later": "## Later" and "### Later ideas".
# Amendment 117.1, from the verifier: the forms Markdown allows. A milestone may be written "1)" or "1.", bold with
# ** or __, indented up to 3 spaces, with more than one space after the number, in a file with a BOM or CRLF line
# ends. Lines inside a code fence or an HTML comment aren't milestones. A Later heading may be indented up to 3
# spaces, have a tab after its #s, or be a line underlined with = or -.
source "$(dirname "$0")/../lib/factory.sh"
T="$ROOT/test/acceptance/93-roadmap.test.sh"
four=("The factory tests itself" "Locks are tags" "No unproven pass" "Specs live with the code")
# roadmap <file> <title>...: a roadmap with a heading, a text line and these milestones, numbered from 1.
# ITEM is a printf format for an item, given its number and title; the default is "%s. **%s**".
roadmap() {
  local out="$1" i=1 t; shift
  { echo "# Roadmap"; echo; echo "Text before the list."; echo; echo "## Roadmap"; echo
    for t in "$@"; do
      # shellcheck disable=SC2059 # ITEM is the format.
      printf "${ITEM:-%s. **%s**}" "$i" "$t"; echo ": done when it works."; echo "   Scope: some things."
      i=$((i + 1))
    done
  } > "$out"
}
runs() { ROADMAP="$1" bash "$T" >/dev/null 2>&1; }
passes() { runs "$1" || fail "the roadmap test fails on a roadmap that should pass ($2):
$(cat "$1")"; }
fails() { ! runs "$1" || fail "the roadmap test passes on a roadmap that should fail ($2):
$(cat "$1")"; }

r="$FX/roadmap.md"
roadmap "$r" "${four[@]}"; passes "$r" "the four alone"
roadmap "$r" "${four[@]}" "Easy to adopt" "Runs on a schedule"; passes "$r" "the four, then today's two"
roadmap "$r" "${four[@]}" "Easy to adopt" "Runs on a schedule" "A new milestone"; passes "$r" "a new milestone added"
roadmap "$r" "${four[@]}" "Something else first"; passes "$r" "a different fifth milestone"

for i in 0 1 2 3; do
  rest=(); for j in 0 1 2 3; do [ "$j" = "$i" ] || rest+=("${four[$j]}"); done
  roadmap "$r" "${rest[@]}" "Easy to adopt"; fails "$r" "lacks ${four[$i]}"
done
for i in 0 1 2; do
  sw=("${four[@]}"); tmp="${sw[$i]}"; sw[i]="${sw[$((i + 1))]}"; sw[i + 1]="$tmp"
  roadmap "$r" "${sw[@]}"; fails "$r" "${four[$i]} and ${four[$((i + 1))]} swapped"
done
roadmap "$r" "${four[0]}" "${four[1]}" "${four[2]}" "A new milestone" "${four[3]}"; fails "$r" "a new milestone before the fourth"

for h in "## Later" "### Later ideas"; do
  roadmap "$r" "${four[@]}"; printf '\n%s\n\n- an idea\n' "$h" >> "$r"; fails "$r" "a heading '$h'"
done

# Amendment 117.1.
for form in '%s) **%s**' '%s. __%s__' ' %s. **%s**' '   %s. **%s**' '%s.  **%s**'; do
  ITEM="$form" roadmap "$r" "${four[@]}" "A new milestone"; passes "$r" "items written '$form'"
  ITEM="$form" roadmap "$r" "${four[1]}" "${four[0]}" "${four[2]}" "${four[3]}"; fails "$r" "items written '$form', first two swapped"
done
roadmap "$r" "${four[@]}"; { printf '\xef\xbb\xbf'; cat "$r"; } > "$r.bom"; passes "$r.bom" "a BOM before line 1"
roadmap "$r" "${four[@]}"; sed $'s/$/\r/' "$r" > "$r.crlf"; passes "$r.crlf" "CRLF line ends"
for wrap in fence comment; do
  roadmap "$r" "${four[1]}" "${four[0]}" "${four[2]}" "${four[3]}"
  { if [ "$wrap" = fence ]; then echo '```'; else echo '<!--'; fi
    for i in 0 1 2 3; do echo "$((i + 1)). **${four[$i]}**"; done
    if [ "$wrap" = fence ]; then echo '```'; else echo '-->'; fi
    cat "$r"; } > "$r.$wrap"
  fails "$r.$wrap" "the four in order inside a $wrap, then a list with the first two swapped"
done
for h in '   ## Later' $'##\tLater' $'Later\n-----' $'Later ideas\n==========='; do
  roadmap "$r" "${four[@]}"; printf '\n%s\n\n- an idea\n' "$h" >> "$r"; fails "$r" "a heading '$h'"
done
exit 0
