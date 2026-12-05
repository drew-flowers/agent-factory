#!/usr/bin/env bash
# #109: When someone searches README.md and every file under skills/ for SPEC.md and for "For /shape", then the
# search finds nothing.
# "Every file": each file under skills/ at any depth, hidden files included, read as bytes. SPEC.md is matched in any
# case. "For /shape" keeps its capital F, because "ready for /shape" is a different phrase, but the space may be any
# run of whitespace, a line break included, and "## For /shape" is the same text.
source "$(dirname "$0")/../lib/factory.sh"
[ -f "$ROOT/README.md" ] || fail "no README.md"
[ -d "$ROOT/skills" ] || fail "no skills/ folder"
n=0
while IFS= read -r -d '' f; do
  n=$((n + 1))
  rel="${f#"$ROOT"/}"
  ! LC_ALL=C grep -aqiF 'SPEC.md' "$f" || fail "$rel mentions SPEC.md: $(LC_ALL=C grep -aniF 'SPEC.md' "$f")"
  ! LC_ALL=C tr '\r\n\t' '   ' <"$f" | LC_ALL=C grep -aqE 'For[[:space:]]+/shape' \
    || fail "$rel mentions For /shape: $(LC_ALL=C grep -anE 'For([[:space:]]+/shape|[[:space:]]*$)' "$f")"
done < <(find "$ROOT/README.md" "$ROOT/skills" -type f -print0)
[ "$n" -gt 1 ] || fail "found no files under skills/"
exit 0
