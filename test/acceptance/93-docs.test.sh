#!/usr/bin/env bash
# #93: The docs in docs/.
# Given each file in docs/specs, then it has the headings "## Intent", "## Behaviour" and "## Out of scope".
# Given each file in docs/adrs, named NNNN-<slug>.md, then it has the headings "## Context", "## Decision",
# "## Options rejected", "## Consequences" and "## Status". The numbers start at 0001 and have no gaps.
# Given any file in docs/specs or docs/adrs, then no line starts with ">".
# Files whose names start with a dot, such as .gitkeep, aren't specs or ADRs. Nor is a model beside its spec, a .tla or
# .cfg file (#681). "Has the heading": a line that is exactly the heading. <slug> is lowercase letters, digits and
# hyphens. "Starts with >": after any spaces.
# Given docs/README.md, then it has one line, with a link, for each file in docs/specs and docs/adrs. It has no
# line for a file that doesn't exist. It has the terms from SPEC.md.
# "Each file": each file in those folders whose name doesn't start with a dot, so .gitkeep needs no line, and that is no
# model. "A line, with a link": exactly one line contains the Markdown link target "(specs/<name>)" or "(adrs/<name>)".
# "No line for a file that doesn't exist": every link target in the index that starts with specs/ or adrs/ names a
# file that exists, whatever heading the part after "#" names (#681). "The terms": under "## Terms", a line names each
# of the terms SPEC.md defined: Owner, Criterion, Locked tests, Verifier, Check, Gate and Trunk.
# Given docs/roadmap.md, then it has SPEC.md's milestones, in order, with the same titles, and no Later list.
# #117 relaxed it so /shape can add milestones: the first four milestones are "The factory tests itself", "Locks are
# tags", "No unproven pass" and "Specs live with the code", in that order, and any milestones may follow them.
# "The milestones": the numbered items whose title is in bold, such as "1. **The factory tests itself**", read as
# Markdown reads them: "1." or "1)", ** or __, indented up to 3 spaces, and not inside a code fence or an HTML
# comment. "No Later list": no heading that contains "Later", as # heading (indented up to 3 spaces) or as a line
# underlined with = or -. ROADMAP names another file to check, for #117's tests.
# The specs and ADRs are read by the shell itself, not one grep for each heading.
source "$(dirname "$0")/../lib/factory.sh"

# has_line <text> <line>: <text>, read as lines, has a line that is exactly <line>.
has_line() { [[ $'\n'"$1"$'\n' == *$'\n'"$2"$'\n'* ]]; }
QUOTE_RE=$'\n''[[:space:]]*>'
# has_quote <text>: a line of <text> starts with ">", after any spaces.
has_quote() { [[ $'\n'"$1" =~ $QUOTE_RE ]]; }

# The specs and ADRs.
specs=0
for f in "$ROOT"/docs/specs/*; do
  [ -f "$f" ] || continue; name="${f##*/}"; case "$name" in .* | *.tla | *.cfg) continue ;; esac
  specs=$((specs + 1))
  text="$(<"$f")"
  for h in "## Intent" "## Behaviour" "## Out of scope"; do
    has_line "$text" "$h" || fail "$name has no heading: $h"
  done
  ! has_quote "$text" || fail "$name has a line that starts with >"
done
[ "$specs" -gt 0 ] || fail "docs/specs has no specs"
want=1
for f in "$ROOT"/docs/adrs/*; do
  [ -f "$f" ] || continue; name="${f##*/}"; case "$name" in .*) continue ;; esac
  [[ "$name" =~ ^([0-9]{4})-[a-z0-9-]+\.md$ ]] || fail "$name isn't named NNNN-<slug>.md"
  [ "$((10#${BASH_REMATCH[1]}))" = "$want" ] || fail "$name: expected the number $(printf '%04d' "$want")"
  want=$((want + 1))
  text="$(<"$f")"
  for h in "## Context" "## Decision" "## Options rejected" "## Consequences" "## Status"; do
    has_line "$text" "$h" || fail "$name has no heading: $h"
  done
  ! has_quote "$text" || fail "$name has a line that starts with >"
done
[ "$want" -gt 1 ] || fail "docs/adrs has no ADRs"

# The index.
idx="$ROOT/docs/README.md"
[ -f "$idx" ] || fail "no docs/README.md"
n=0
for dir in specs adrs; do
  for f in "$ROOT/docs/$dir"/*; do
    [ -f "$f" ] || continue
    name="${f##*/}"
    case "$name" in .* | *.tla | *.cfg) continue ;; esac
    n=$((n + 1))
    c=0
    while IFS= read -r l || [ -n "$l" ]; do
      case "$l" in *"($dir/$name)"*) c=$((c + 1)) ;; esac
    done < "$idx"
    [ "$c" = 1 ] || fail "docs/README.md has $c lines that link $dir/$name, not 1"
  done
done
[ "$n" -gt 0 ] || fail "docs/specs and docs/adrs have no files"
while IFS= read -r target; do
  [ -f "$ROOT/docs/${target%%#*}" ] || fail "docs/README.md links $target, which doesn't exist"
done < <(grep -oE '\((specs|adrs)/[^)]+\)' "$idx" | tr -d '()')
terms="$(awk '/^## Terms$/{t=1; next} /^## /{t=0} t' "$idx")"
for term in Owner Criterion "Locked tests" Verifier Check Gate Trunk; do
  grep -qiF "$term" <<<"$terms" || fail "the Terms section doesn't name: $term"
done

# The roadmap.
f="${ROADMAP:-$ROOT/docs/roadmap.md}"
[ -f "$f" ] || fail "no roadmap at $f"
# Prints each milestone's title, one a line, then "LATER: <line>" for each Later heading.
read_roadmap() {
  python3 - "$1" <<'PY'
import re, sys
text = open(sys.argv[1], 'rb').read().decode('utf-8', 'replace').lstrip('﻿')
text = re.sub(r'<!--.*?(-->|$)', '', text, flags=re.S)
lines = text.splitlines()
fence = None
item = re.compile(r' {0,3}\d{1,9}[.)][ \t]+(\*\*|__)(.+?)\1')
atx = re.compile(r' {0,3}#{1,6}([ \t].*)?$')
setext = re.compile(r' {0,3}(=+|-+)[ \t]*$')
block = re.compile(r' {0,3}([-+*]|\d{1,9}[.)])([ \t]|$)|( {0,3}#)|( {0,3}>)')
prev = ''
for line in lines:
    m = re.match(r' {0,3}(`{3,}|~{3,})', line)
    if fence:
        if m and m.group(1)[0] == fence[0] and len(m.group(1)) >= len(fence) and not line.strip(m.group(1)[0] + ' \t'):
            fence = None
        prev = ''
        continue
    if m:
        fence = m.group(1)
        prev = ''
        continue
    mi = item.match(line)
    if mi:
        print(mi.group(2))
    if atx.match(line) and 'Later' in line:
        print('LATER: ' + line)
    if setext.match(line) and prev.strip() and not block.match(prev) and 'Later' in prev:
        print('LATER: ' + prev)
    prev = line
PY
}
out="$(read_roadmap "$f")" || fail "can't read $f"
want="$(printf '%s\n' "The factory tests itself" "Locks are tags" "No unproven pass" "Specs live with the code")"
got="$(grep -v '^LATER: ' <<<"$out" | head -n 4)"
[ "$got" = "$want" ] || fail "the first four milestones aren't the ones milestones 1 to 4 built, in order:
$(diff <(echo "$want") <(echo "$got"))"
! grep -q '^LATER: ' <<<"$out" || fail "the roadmap has a Later heading: $(grep '^LATER: ' <<<"$out")"
exit 0
