#!/usr/bin/env bash
# #177: The list holds each file of the factory's scripts, templates, hooks and workflows that already has no other
# comment, and `.factory/check.sh .` passes.
# The rule is an executable in .factory/rules/, so the check runs it, and it finds nothing in this repo. Each file
# that isn't on the list has a comment that the rule would report: its text, put at a listed path of its kind,
# gives a finding.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/177-lib.sh"
[ -f "$RULE" ] && [ -x "$RULE" ] || fail "no executable $RULE"
mode="$(git -C "$ROOT" ls-files -s -- .factory/rules/comments.sh | cut -d' ' -f1)"
[ "$mode" = 100755 ] || fail "git doesn't hold .factory/rules/comments.sh as an executable: mode '$mode'"

STATUS=0
(cd "$FX" && "$RULE" "$ROOT") > "$OUT" 2>&1 || STATUS=$?
expect_nothing

list="$(listed)"
yaml_rule
n=0
while IFS= read -r f; do
  if printf '%s\n' "$list" | grep -qxF -- "$f"; then n=$((n + 1)); continue; fi
  rm -rf "$CO"; mkdir -p "$CO"
  case "$f" in
    *.yml | *.yaml) mkdir -p "$(dirname "$CO/$YML")"; cp "$ROOT/$f" "$CO/$YML"; run_rule "$FX/yaml-rule" ;;
    *) mkdir -p "$(dirname "$CO/$SH")"; cp "$ROOT/$f" "$CO/$SH"; run_rule ;;
  esac
  [ "$STATUS" = 1 ] || fail "$f has no other comment, so it belongs on the list in .factory/rules/comments.sh"
done < <(candidates)
[ "$n" -gt 0 ] || fail "the list holds none of the candidates"
exit 0
