# shellcheck shell=bash
# For the #547 tests: the list of narrowed criteria in counts.sh's "## Counts" section. Source test/lib/factory.sh and
# 183-lib.sh first.

# n_pr <pr> <head ref> <body>: PR <pr> from branch <head ref>, with this body and its URL, as m_url gives one.
n_pr() {
  m_pr "$1" "$2" closed
  fx_state --arg pr "$1" --arg b "$3" --arg u "https://github.com/o/r/pull/$1" \
    '.pulls[$pr].body = $b | .pulls[$pr].html_url = $u'
}

# narrowed_count: the number in the section's line "Narrowed criteria: <N>", in any case. Prints nothing when the
# section has no such line.
narrowed_count() {
  awk '{ sub(/\r$/, "") } /^## / { ins = ($0 ~ /^## Counts[ \t]*$/); next }
    ins && tolower($0) ~ /^narrowed criteria: / { sub(/^[^:]*: /, ""); print; exit }' "$OUT"
}

# narrowed_items: the list items below that line, one a line, in order. The list may start after blank lines, and ends
# at the first line that isn't a list item.
narrowed_items() {
  awk '{ sub(/\r$/, "") } /^## / { ins = ($0 ~ /^## Counts[ \t]*$/); next }
    !ins { next }
    !at && tolower($0) ~ /^narrowed criteria: / { at = 1; next }
    !at { next }
    !started && /^[ \t]*$/ { next }
    /^[-*+][ \t]/ { started = 1; print; next }
    { exit }' "$OUT"
}

# expect_narrowed <N>: the line says <N>, and <N> list items follow it.
expect_narrowed() {
  local got
  got="$(narrowed_count)"
  [ "$got" = "$1" ] || fail "narrowed criteria: expected $1, got '$got'"
  got="$(narrowed_items | grep -c .)"
  [ "$got" = "$1" ] || fail "expected $1 list items below the narrowed line, got $got: $(narrowed_items)"
}

# expect_narrowed_item <k> <issue> <text> <PR's URL>: the k-th item, from 1, names #<issue>, and holds the text and
# the URL, and not the mark.
expect_narrowed_item() {
  local item
  item="$(narrowed_items | sed -n "$1p")"
  [ -n "$item" ] || fail "no list item $1 below the narrowed line"
  grep -qE "#$2([^0-9]|\$)" <<<"$item" || fail "item $1 doesn't name issue #$2: $item"
  grep -qF -- "$3" <<<"$item" || fail "item $1 doesn't hold '$3': $item"
  grep -qF -- "$4" <<<"$item" || fail "item $1 doesn't hold the URL $4: $item"
  if grep -qF 'factory-criterion-narrowed:' <<<"$item"; then fail "item $1 holds the mark: $item"; fi
}
