#!/usr/bin/env bash
# #131: Given H1, when H2 differs from H1 only in white space, then the gate doesn't carry the verdict over.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/131-lib.sh"

# H1 adds "    admin = yes" after line 3 of users.conf. H2 is H1 with one change of white space: in the line that
# the PR added, in a line next to it, in a line of the changed file far from it, as a blank line, or in a line
# ending.
for ws in trailing-space tab no-indent next-line far-line blank-line crlf; do
  ( source "$(dirname "$0")/../lib/factory.sh"
    fx_repo main on
    stanzas 6 > "$WORK/users.conf"
    h1 users.conf 3 '    admin = yes'
    f="$WORK/users.conf"
    # awk, not sed: BSD sed has no \t, \n or \r.
    case "$ws" in
      trailing-space) awk 'NR == 4 { $0 = $0 " " } 1' "$f" ;;
      tab) awk 'NR == 4 { sub(/^    /, "\t") } 1' "$f" ;;
      no-indent) awk 'NR == 4 { sub(/^    /, "") } 1' "$f" ;;
      next-line) awk 'NR == 5 { $0 = " " $0 } 1' "$f" ;;
      far-line) awk 'NR == 28 { $0 = $0 " " } 1' "$f" ;;
      blank-line) awk '1; NR == 4 { print "" }' "$f" ;;
      crlf) awk 'NR == 4 { $0 = $0 "\r" } 1' "$f" ;;
    esac > "$FX/ws.tmp" || fail "awk"
    mv "$FX/ws.tmp" "$f"
    h2
    git -C "$WORK" diff --quiet "$OLD_HEAD" "$NEW_HEAD" && fail "setup: H2 is H1"
    git -C "$WORK" diff --quiet -w --ignore-blank-lines "$OLD_HEAD" "$NEW_HEAD" \
      || fail "setup: H2 differs from H1 in more than white space"
    expect_no_carry
  ) || { echo "case: $ws" >&2; exit 1; }
done
exit 0
