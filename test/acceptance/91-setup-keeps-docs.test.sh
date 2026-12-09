#!/usr/bin/env bash
# shellcheck disable=SC2034 # expect_status, from the sourced library, reads STATUS.
# #91: Given a repo where those files exist, then setup.sh leaves each one unchanged and prints "kept <path>".
# Each of the 4 files on its own, with some content and empty. "Prints kept <path>": a line of the output contains
# "kept" and the path. The other files are still created.
source "$(dirname "$0")/../lib/factory.sh"
all="docs/README.md docs/roadmap.md docs/specs/.gitkeep docs/adrs/.gitkeep"
for mine in $all; do
  for content in "my own $mine" ""; do
    ( source "$(dirname "$0")/../lib/factory.sh"
      fx_new_repo
      mkdir -p "$(dirname "$WORK/$mine")"
      printf '%s' "$content" > "$WORK/$mine"
      fx_setup
      expect_status 0
      [ "$(cat "$WORK/$mine")" = "$content" ] || fail "setup.sh changed $mine"
      grep -F "kept" "$OUT" | grep -qF "$mine" || fail "setup.sh didn't print kept $mine"
      for f in $all; do [ -f "$WORK/$f" ] || fail "setup.sh didn't create $f"; done
    ) || { echo "with my own $mine, content: '$content'" >&2; exit 1; }
  done
done
exit 0
