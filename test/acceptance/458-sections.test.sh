#!/usr/bin/env bash
# #458: Given a git repo where a "##" section of a Markdown file holds a changed line, when audit.sh --base <ref>
# <file> runs, then the text that it sends to the reader holds that whole section, names each changed line as
# changed, and holds no section that has no changed line.
# - A changed line is a line of the file at HEAD that git diff <ref>...HEAD adds or changes. Where the diff deletes
#   lines and adds none in their place, the line before the deletion and the line after it are changed lines too:
#   a deletion in a section, at a section's end, of a whole section, at the start and at the end of the file.
# - A section starts at a line that starts with "## " outside a fenced code block, and ends before the next such
#   line or at the end of the file. The lines before the first such line are a section too. "###" and "##x" don't
#   start a section, and nor does "## x" inside a fenced code block.
# - Edges: a changed heading line, a changed line before the first heading, a changed last line, a change of two
#   sections that leaves a section between them, and a changed line with bytes that aren't UTF-8.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/277-lib.sh"
source "$(dirname "$0")/458-lib.sh"

# The lines of the file at the base. Sections: 1-3, 4-9, 10-12, 13-14.
base=('# A skill' 'Intro one.' 'Intro two.' '## First' 'First one.' 'First two.' '### Sub' 'Sub body.' '##Tight'
  '## Second' 'Second one.' 'Second two.' '## Third' 'Third one.')
fence=('## One' 'One body.' '```' '## x' '```' 'After the fence.' '## Two' 'Two body.')
repo_init
for f in body sub heading intro last delmid delsec delstart delend two replace; do fx_text "$f.md" "${base[@]}"; done
fx_text fence.md "${fence[@]}"
printf '## A\nBad \xff one.\nOther.\n## B\nB body.\n' > "$CO/bad.md"
commit base
cg branch base

# with <file> <n> <line>: set line <n> of <file> to <line>.
with() {
  python3 - "$CO/$1" "$2" "$3" <<'PY'
import sys
p, n, line = sys.argv[1], int(sys.argv[2]), sys.argv[3]
lines = open(p).read().split("\n")
lines[n - 1] = line
open(p, "w").write("\n".join(lines))
PY
}
# without <file> <from> <to>: delete lines <from> to <to> of <file>.
without() { sed -i.bak "$2,$3d" "$CO/$1" && rm -f "$CO/$1.bak"; }

with body.md 11 'Second one, changed.'
with sub.md 8 'Sub body, changed.'
with heading.md 10 '## Second part'
with intro.md 2 'Intro one, changed.'
with last.md 14 'Third one, changed.'
without delmid.md 12 12
without delsec.md 10 12
without delstart.md 1 1
without delend.md 14 14
with two.md 5 'First one, changed.'
with two.md 14 'Third one, changed.'
python3 - "$CO/replace.md" <<'PY'
import sys
p = sys.argv[1]
lines = open(p).read().split("\n")
lines[4:6] = ["New a.", "New b.", "New c."]
open(p, "w").write("\n".join(lines))
PY
with fence.md 6 'After the fence, changed.'
printf '## A\nBad \xff two.\nOther.\n## B\nB body.\n' > "$CO/bad.md"
commit head

# sends <file> <description>: audit.sh --base base <file> asks claude once, and sends what <description> says.
sends() {
  answers none
  audit_run --base base "$1"
  expect_status 0
  expect_stdout 'audit: none'
  expect_calls 1
  expect_message 1 HEAD "$1 $2"
}
sends body.md 'sent 10-12 named 11'
sends sub.md 'sent 4-9 named 8'
sends heading.md 'sent 10-12 named 10'
sends intro.md 'sent 1-3 named 2'
sends last.md 'sent 13-14 named 14'
sends delmid.md 'sent 10-13 named 11-12'
sends delsec.md 'sent 4-11 named 9-10'
sends delstart.md 'sent 1-2 named 1'
sends delend.md 'sent 13 named 13'
sends two.md 'sent 4-9,13-14 named 5,14'
sends replace.md 'sent 4-10 named 5-7'
sends fence.md 'sent 1-6 named 6'
sends bad.md 'sent 1-3 named 2'

answers none
audit_run --base base body.md two.md
expect_status 0
expect_calls 1
expect_message 1 HEAD 'body.md sent 10-12 named 11' 'two.md sent 4-9,13-14 named 5,14'
exit 0
