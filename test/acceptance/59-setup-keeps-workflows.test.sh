#!/usr/bin/env bash
# #59: Given a repo that already has a file with either name in .github/workflows/, when setup.sh runs, then it
# leaves that file unchanged and says it kept it.
# Each name on its own, so the other one still gets added. "Says it kept it": a line of the output says "kept"
# and names the file. An empty file counts as a file.
source "$(dirname "$0")/../lib/factory.sh"
T="$ROOT/skills/shape/templates"
for mine in factory-lock.yml factory-cleanup.yml; do
  for content in "name: my own $mine" ""; do
    ( source "$(dirname "$0")/../lib/factory.sh"
      fx_new_repo
      mkdir -p "$WORK/.github/workflows"
      printf '%s' "$content" > "$WORK/.github/workflows/$mine"
      fx_setup
      expect_status 0
      [ "$(cat "$WORK/.github/workflows/$mine")" = "$content" ] || fail "setup.sh changed .github/workflows/$mine"
      grep -E "kept" "$OUT" | grep -qF ".github/workflows/$mine" || fail "setup.sh didn't say it kept .github/workflows/$mine"
      other=factory-lock.yml; [ "$mine" = factory-lock.yml ] && other=factory-cleanup.yml
      cmp -s "$T/$other" "$WORK/.github/workflows/$other" || fail "setup.sh didn't add .github/workflows/$other"
    ) || { echo "with my own $mine, content: '$content'" >&2; exit 1; }
  done
done
exit 0
