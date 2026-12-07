#!/usr/bin/env bash
# #201: Given this repo, when .factory/rules/comments.sh . runs, then it prints nothing and exits 0. With the three
# files on the list, that means each of them keeps only the comments that ADR 0025 keeps: each one's text, put at a
# listed path, gives no finding.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/177-lib.sh"
source "$(dirname "$0")/201-lib.sh"
STATUS=0
(cd "$ROOT" && .factory/rules/comments.sh .) > "$OUT" 2>&1 || STATUS=$?
expect_nothing

STATUS=0
(cd "$FX" && "$ROOT/.factory/rules/comments.sh" "$ROOT") > "$OUT" 2>&1 || STATUS=$?
expect_nothing

listed_sh
while IFS= read -r f; do
  [ -f "$ROOT/$f" ] || fail "no $f"
  rm -rf "$CO"; mkdir -p "$(dirname "$CO/$SH")"
  cp "$ROOT/$f" "$CO/$SH"
  run_rule
  [ "$STATUS" = 0 ] && [ ! -s "$OUT" ] || fail "$f has a comment that the rule refuses"
done < <(files_201)
exit 0
