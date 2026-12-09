#!/usr/bin/env bash
# #214: Given skills/shape/templates/config and this repo's .factory/config, then the comment above MAX_LINES
# says that files in ACCEPTANCE_DIR don't count.
# The comment is the block of comment lines directly above the MAX_LINES= line. One of its sentences names
# ACCEPTANCE_DIR and says that something doesn't count.
source "$(dirname "$0")/../lib/factory.sh"
for f in skills/shape/templates/config .factory/config; do
  [ -f "$ROOT/$f" ] || fail "no $f"
  comment="$(sed $'s/\r$//' "$ROOT/$f" | awk '
    /^MAX_LINES=/ { print block; found = 1; exit }
    /^#/ { sub(/^#[[:space:]]?/, ""); block = block " " $0; next }
    { block = "" }
    END { if (!found) exit 1 }')" || fail "$f has no MAX_LINES= line"
  [ -n "$comment" ] || fail "$f has no comment directly above MAX_LINES"
  said=""
  while IFS= read -r s; do
    if grep -qF 'ACCEPTANCE_DIR' <<<"$s" \
       && grep -qiE "(don't|do not|doesn't|does not|aren't|are not|never) count" <<<"$s"; then said=1; fi
  done < <(awk '{ n = split($0, s, /\. /); for (i = 1; i <= n; i++) print s[i] }' <<<"$comment")
  [ -n "$said" ] || fail "$f: the comment above MAX_LINES doesn't say that files in ACCEPTANCE_DIR don't count: $comment"
done
