#!/usr/bin/env bash
# Create a design lab, and point a product repo's CLAUDE.md at it.
# Safe to rerun: it never overwrites existing files.
#   setup.sh <lab-dir> [product-repo]
# product-repo defaults to the git repo containing lab-dir. Pass it when the lab lives elsewhere.
set -eu
T="$(cd "$(dirname "$0")/../templates" && pwd)"
LAB="${1:?usage: setup.sh <lab-dir> [product-repo]}"
mkdir -p "$LAB"/topics "$LAB"/sandbox "$LAB"/experiments
LAB="$(cd "$LAB" && pwd)"

put() { [ -e "$2" ] && echo "kept $2" || { cp "$T/$1" "$2"; echo "added $2"; }; }
put LAB.md "$LAB/LAB.md"
put gitignore "$LAB/.gitignore"

PRODUCT="${2:-$(git -C "$LAB" rev-parse --show-toplevel 2>/dev/null || true)}"
if [ -z "$PRODUCT" ]; then
  echo "no product repo given; pass it as the second argument to add the ## Lab section to its CLAUDE.md"
  exit 0
fi
PRODUCT="$(cd "$PRODUCT" && pwd)"
if [ "$PRODUCT" = "$LAB" ]; then
  echo "the lab is its own repo; pass the product repo as the second argument to point it here"
  exit 0
fi
case "$LAB/" in
  "$PRODUCT"/*) WHERE="\`${LAB#"$PRODUCT"/}/\`" ;;
  *)
    WHERE="\`$LAB/\`, outside this repo"
    URL="$(git -C "$LAB" remote get-url origin 2>/dev/null || true)"
    [ -n "$URL" ] && WHERE="$WHERE (cloned from \`$URL\`)"
    ;;
esac
if [ -f "$PRODUCT/CLAUDE.md" ] && grep -q '^## Lab' "$PRODUCT/CLAUDE.md"; then
  echo "kept the ## Lab section in $PRODUCT/CLAUDE.md"
else
  sed "s|LAB_PATH|$WHERE|" "$T/CLAUDE-lab.md" >> "$PRODUCT/CLAUDE.md"
  echo "added the ## Lab section to $PRODUCT/CLAUDE.md"
fi
echo "Next: keep the product build and tooling from picking up the lab, and add it to PROTECTED in .factory/config if there is one."
