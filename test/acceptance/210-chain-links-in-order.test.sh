#!/usr/bin/env bash
# #210: Given skills/shape/SKILL.md, then its Workflow names the six links of the purpose chain in order: purpose,
# core loop, the quantity that matters, invariants, parameters and features.
# "Names in order": in the Workflow's text (see 210-lib.sh), joined into one line, "purpose", "core loop",
# "quantity that matters", "invariant", "parameter" and "feature" appear in this order, in any case, the whole run
# within 1500 characters, so that they are one list and not words scattered over the steps.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/210-lib.sh"
text="$(paragraphs | tr '\n' ' ' | tr '[:upper:]' '[:lower:]')"
awk -v t="$text" 'BEGIN {
  n = split("purpose|core loop|quantity that matters|invariant|parameter|feature", link, "|")
  for (s = 1; s <= length(t); s++) {
    if (substr(t, s, length(link[1])) != link[1]) continue
    pos = s + length(link[1]); ok = 1
    for (i = 2; i <= n; i++) {
      j = index(substr(t, pos), link[i])
      if (j == 0) { ok = 0; break }
      pos += j - 1 + length(link[i])
    }
    if (ok && pos - s <= 1500) exit 0
  }
  exit 1
}' || fail "shape's Workflow doesn't name the six links in order: purpose, core loop, the quantity that matters, \
invariants, parameters and features"
exit 0
