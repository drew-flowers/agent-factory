#!/usr/bin/env bash
# #93: Given docs/roadmap.md, then it has SPEC.md's milestones, in order, with the same titles, and no Later list.
# #117 relaxed it so /shape can add milestones: the first four milestones are "The factory tests itself", "Locks are
# tags", "No unproven pass" and "Specs live with the code", in that order, and any milestones may follow them.
# "The milestones": the numbered items whose title is in bold, such as "1. **The factory tests itself**", read as
# Markdown reads them: "1." or "1)", ** or __, indented up to 3 spaces, and not inside a code fence or an HTML
# comment. "No Later list": no heading that contains "Later", as # heading (indented up to 3 spaces) or as a line
# underlined with = or -. ROADMAP names another file to check, for #117's tests.
source "$(dirname "$0")/../lib/factory.sh"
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
