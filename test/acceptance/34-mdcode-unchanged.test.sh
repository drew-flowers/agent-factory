#!/usr/bin/env bash
# #34: Given a Markdown file with no fence that a list item indents, when mdcode.py reads it, then its output is
# the same as before this change.
# The file has fences indented by 0 to 3 spaces, tildes, a longer fence holding a shorter one, a tilde fence that
# a shorter run doesn't close, inline spans of one and two backticks, an unclosed span, and a list item whose
# indented prose isn't a fence. The expected output is mdcode.py's output from before the change.
source "$(dirname "$0")/../lib/factory.sh"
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
