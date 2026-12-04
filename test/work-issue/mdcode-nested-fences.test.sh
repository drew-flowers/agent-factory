#!/usr/bin/env bash
# mdcode.py keeps its output from before #34 for two files that hold fence-like lines indented by 4 or more,
# outside any list item:
# - a top-level block that shows a list item with an indented fence. The inner fence doesn't close the outer one.
# - an indented code block, outside any list, holding ``` lines. They don't open a fence.
source "$(dirname "$0")/../lib/factory.sh"
cat > "$FX/a.md" <<'MD'
# A

An example of a skill step:

```markdown
1. Run this:

    ```bash
    gh api x
    ```
```

After, `span` here.

```bash
real code
```
MD
expected="$(printf '%s\n' '6'$'\t''1. Run this:' '7'$'\t' '8'$'\t''    ```bash' '9'$'\t''    gh api x' \
  '10'$'\t''    ```' '13'$'\t''span' '16'$'\t''real code')"
[ "$(md_code "$FX/a.md")" = "$expected" ] || fail "an example's indented fence changed the output:
$(diff <(echo "$expected") <(md_code "$FX/a.md"))"

cat > "$FX/b.md" <<'MD'
# B

An indented code block, outside any list:

    ```
    not a fence
    ```

After, `span` here.
MD
[ "$(md_code "$FX/b.md")" = "9"$'\t'"span" ] || fail "an indented code block opened a fence: $(md_code "$FX/b.md")"
exit 0
