# shellcheck shell=bash
# For the #347 tests: the decisions that no principle covers, in counts.sh's "## Counts" section. Source
# test/lib/factory.sh and 183-lib.sh first.

# decisions_count: the number in the section's line "decisions that no principle covers: <N>", in any case. Prints
# nothing when the section has no such line.
decisions_count() {
  awk '{ sub(/\r$/, "") } /^## / { ins = ($0 ~ /^## Counts[ \t]*$/); next }
    ins && tolower($0) ~ /^decisions that no principle covers: / { sub(/^[^:]*: /, ""); print; exit }' "$OUT"
}

# decision_items: the list items below the line "decisions that no principle covers: <N>", one a line, in order.
# The list may start after blank lines, and ends at the first line that isn't a list item. Prints nothing when no
# list follows the line.
decision_items() {
  awk '{ sub(/\r$/, "") } /^## / { ins = ($0 ~ /^## Counts[ \t]*$/); next }
    !ins { next }
    !at && tolower($0) ~ /^decisions that no principle covers: / { at = 1; next }
    !at { next }
    !started && /^[ \t]*$/ { next }
    /^[-*+][ \t]/ { started = 1; print; next }
    { exit }' "$OUT"
}

# expect_decisions <N>
expect_decisions() {
  local got
  got="$(decisions_count)"
  [ "$got" = "$1" ] || fail "decisions that no principle covers: expected $1, got '$got'"
}

# expect_item <k> <issue> <first line> <URL>: the k-th item, from 1, has "#<issue>", the decision's first line and
# the URL of its comment.
expect_item() {
  local item
  item="$(decision_items | sed -n "$1p")"
  [ -n "$item" ] || fail "no list item $1 below the decisions line"
  grep -qE "#$2([^0-9]|\$)" <<<"$item" || fail "item $1 doesn't name issue #$2: $item"
  grep -qF -- "$3" <<<"$item" || fail "item $1 doesn't hold the first line '$3': $item"
  grep -qF -- "$4" <<<"$item" || fail "item $1 doesn't hold the URL $4: $item"
}

# decisions_issues: the issues in the fake GitHub's state whose body's last line, after any trailing newlines, is
# "factory-counts: decisions milestone <M>", as JSON, one a line.
decisions_issues() {
  jq -c --arg m "factory-counts: decisions milestone $1" \
    '.issues[] | select((.body // "") | sub("\n+$"; "") | split("\n") | last == $m)' "$FAKE_GH_STATE"
}
