#!/usr/bin/env bash
# #34: Given a Markdown file with a fenced block inside a list item, indented by 4 to 8 spaces, when mdcode.py reads
# it, then it prints each line of that block.
# Each indent from 4 to 8, with backticks and with tildes, in a numbered and a bulleted item. "Prints each line":
# an output line with the source line's number holds that line's text, inline spans included, so a line isn't
# reduced to its spans. The fence lines themselves aren't code, and prose after the block is read as prose again.
source "$(dirname "$0")/../lib/factory.sh"
for indent in 4 5 6 7 8; do
  for fence in '```' '~~~'; do
    for item in '1. Run this:' '- Run this:'; do
      ( source "$(dirname "$0")/../lib/factory.sh"
        pad="$(printf '%*s' "$indent" '')"
        { echo "# Doc"; echo; echo "$item"; echo
          echo "$pad${fence}bash"
          echo "${pad}gh api \"repos/x/y\" -f title=\`z\`"
          echo "${pad}echo done"
          echo "$pad$fence"
          echo; echo "After, \`prose span\` here."; } > "$FX/doc.md"
        out="$(md_code "$FX/doc.md")"
        grep -qE "^6	.*gh api \"repos/x/y\" -f title=\`z\`$" <<<"$out" || fail "line 6 of the block isn't printed whole: $out"
        grep -qE "^7	.*echo done$" <<<"$out" || fail "line 7 of the block isn't printed: $out"
        grep -qE "^(5|8)	" <<<"$out" && fail "a fence line is printed as code: $out"
        grep -qxF "10	prose span" <<<"$out" || fail "the prose after the block isn't read as prose: $out"
        exit 0
      ) || { echo "with indent $indent, fence $fence, item '$item'" >&2; exit 1; }
    done
  done
done
exit 0
