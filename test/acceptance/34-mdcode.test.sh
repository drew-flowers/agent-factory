#!/usr/bin/env bash
# #34: test/lib/mdcode.py reads fences in list items.
# Given a Markdown file with a fenced block inside a list item, indented by 4 to 8 spaces, when mdcode.py reads it,
# then it prints each line of that block.
# Each indent from 4 to 8, with backticks and with tildes, in a numbered and a bulleted item. "Prints each line":
# an output line with the source line's number holds that line's text, inline spans included, so a line isn't
# reduced to its spans. The fence lines themselves aren't code, and prose after the block is read as prose again.
# Given a Markdown file with no fence that a list item indents, when mdcode.py reads it, then its output is the same
# as before this change.
# The file has fences indented by 0 to 3 spaces, tildes, a longer fence holding a shorter one, a tilde fence that
# a shorter run doesn't close, inline spans of one and two backticks, an unclosed span, and a list item whose
# indented prose isn't a fence. The expected output is mdcode.py's output from before the change.
source "$(dirname "$0")/../lib/factory.sh"

# has_match <text> <regex>: a line of <text> matches the extended regex.
has_match() {
  local l
  while IFS= read -r l; do [[ "$l" =~ $2 ]] && return 0; done <<<"$1"
  return 1
}

for indent in 4 5 6 7 8; do
  for fence in '```' '~~~'; do
    for item in '1. Run this:' '- Run this:'; do
      ( printf -v pad '%*s' "$indent" ''
        { echo "# Doc"; echo; echo "$item"; echo
          echo "$pad${fence}bash"
          echo "${pad}gh api \"repos/x/y\" -f title=\`z\`"
          echo "${pad}echo done"
          echo "$pad$fence"
          echo; echo "After, \`prose span\` here."; } > "$FX/doc.md"
        out="$(md_code "$FX/doc.md")"
        has_match "$out" "^6	.*gh api \"repos/x/y\" -f title=\`z\`$" || fail "line 6 of the block isn't printed whole: $out"
        has_match "$out" "^7	.*echo done$" || fail "line 7 of the block isn't printed: $out"
        has_match "$out" "^(5|8)	" && fail "a fence line is printed as code: $out"
        has_line=""
        while IFS= read -r l; do [ "$l" != "10	prose span" ] || has_line=1; done <<<"$out"
        [ -n "$has_line" ] || fail "the prose after the block isn't read as prose: $out"
        exit 0
      ) || { echo "with indent $indent, fence $fence, item '$item'" >&2; exit 1; }
    done
  done
done

cat > "$FX/sample.md" <<'MD'
# Sample

Prose with `a span` and ``two `ticks` here`` and an `unclosed span.

```bash
echo one
  indented `inside`
```

   ~~~~
   tilde fence ``` not a close
   ~~~
   still inside
   ~~~~~

````markdown
```
nested
```
````

- a list item with `code` and no fence
    indented prose `x`, not a fence

Last `line`.
MD
expected="$(printf '%s\n' \
  '3'$'\t''a span' \
  '3'$'\t''two `ticks` here' \
  '6'$'\t''echo one' \
  '7'$'\t''  indented `inside`' \
  '11'$'\t''   tilde fence ``` not a close' \
  '12'$'\t''   ~~~' \
  '13'$'\t''   still inside' \
  '17'$'\t''```' \
  '18'$'\t''nested' \
  '19'$'\t''```' \
  '22'$'\t''code' \
  '23'$'\t''x' \
  '25'$'\t''line')"
[ "$(md_code "$FX/sample.md")" = "$expected" ] || fail "mdcode.py's output changed:
$(diff <(echo "$expected") <(md_code "$FX/sample.md"))"
exit 0
