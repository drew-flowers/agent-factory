# shellcheck shell=bash
# For the #389 tests: the list of escalations in counts.sh's "## Counts" section, and the escalation that each
# decision answers. Source test/lib/factory.sh, 183-lib.sh, 319-lib.sh and 347-lib.sh first.

# escalations_count: the number in the section's line "escalations: <N>", in any case. Prints nothing when the
# section has no such line.
escalations_count() {
  awk '{ sub(/\r$/, "") } /^## / { ins = ($0 ~ /^## Counts[ \t]*$/); next }
    ins && tolower($0) ~ /^escalations: / { sub(/^[^:]*: /, ""); print; exit }' "$OUT"
}

# escalation_items: the list items below the line "escalations: <N>", one a line, in order. The list may start after
# blank lines, and ends at the first line that isn't a list item. Prints nothing when no list follows the line.
escalation_items() {
  awk '{ sub(/\r$/, "") } /^## / { ins = ($0 ~ /^## Counts[ \t]*$/); next }
    !ins { next }
    !at && tolower($0) ~ /^escalations: / { at = 1; next }
    !at { next }
    !started && /^[ \t]*$/ { next }
    /^[-*+][ \t]/ { started = 1; print; next }
    { exit }' "$OUT"
}

# expect_escalations <N>: the line says <N>, and <N> list items follow it.
expect_escalations() {
  local got
  got="$(escalations_count)"
  [ "$got" = "$1" ] || fail "escalations: expected $1, got '$got'"
  got="$(escalation_items | grep -c .)"
  [ "$got" = "$1" ] || fail "expected $1 list items below the escalations line, got $got: $(escalation_items)"
}

# comment_urls <text>: how many comment URLs, as m_url makes them, <text> holds.
comment_urls() { grep -oE '#issuecomment-[0-9]+' <<<"$1" | grep -c .; }

# expect_escalation <k> <issue> <escalation's line> <escalation's URL> <decision's line> [decision's URL]: the k-th
# item, from 1, names #<issue>, holds the escalation's line and URL, and holds neither mark. With a decision's URL, it
# holds the decision's line and URL too. Without one, <decision's line> is "no decision", and the item holds no other
# comment URL than the escalation's.
expect_escalation() {
  local item
  item="$(escalation_items | sed -n "$1p")"
  [ -n "$item" ] || fail "no list item $1 below the escalations line"
  grep -qE "#$2([^0-9]|\$)" <<<"$item" || fail "item $1 doesn't name issue #$2: $item"
  grep -qF -- "$3" <<<"$item" || fail "item $1 doesn't hold the escalation's line '$3': $item"
  grep -qF -- "$4" <<<"$item" || fail "item $1 doesn't hold the escalation's URL $4: $item"
  grep -qF -- "$5" <<<"$item" || fail "item $1 doesn't hold '$5': $item"
  if [ -n "${6:-}" ]; then
    grep -qF -- "$6" <<<"$item" || fail "item $1 doesn't hold the decision's URL $6: $item"
  else
    [ "$(comment_urls "$item")" = 1 ] || fail "item $1 has no decision, but holds a URL other than $4: $item"
  fi
  if grep -qiE 'factory-(escalation|decision):' <<<"$item"; then fail "item $1 holds a mark: $item"; fi
}

# expect_not_in_escalation <k> <text>: the k-th item doesn't hold <text>.
expect_not_in_escalation() {
  local item
  item="$(escalation_items | sed -n "$1p")"
  if grep -qF -- "$2" <<<"$item"; then fail "item $1 holds '$2': $item"; fi
}

# expect_answers <k> <escalation's line>: the k-th item below "decisions that no principle covers" holds the line.
expect_answers() {
  local item
  item="$(decision_items | sed -n "$1p")"
  [ -n "$item" ] || fail "no list item $1 below the decisions line"
  grep -qF -- "$2" <<<"$item" || fail "decision item $1 doesn't hold '$2': $item"
}

# expect_quote_answers <body> <URL before> <line> <URL after>: in <body>, <line> comes after <URL before> and before
# <URL after>. An empty URL is the start or the end of the body.
expect_quote_answers() {
  BODY="$1" BEFORE="$2" LINE="$3" AFTER="$4" awk 'BEGIN {
    b = ENVIRON["BODY"]
    lo = ENVIRON["BEFORE"] == "" ? 0 : index(b, ENVIRON["BEFORE"])
    hi = ENVIRON["AFTER"] == "" ? length(b) + 1 : index(b, ENVIRON["AFTER"])
    if (lo == 0 && ENVIRON["BEFORE"] != "" || hi == 0) exit 1
    rest = substr(b, lo + 1, hi - lo - 1)
    exit !(index(rest, ENVIRON["LINE"]) > 0) }' \
    || fail "the queue issue doesn't quote '$3' between '$2' and '$4': $1"
}
