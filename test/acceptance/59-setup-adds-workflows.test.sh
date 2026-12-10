#!/usr/bin/env bash
# #59: Given a repo with no .github/workflows/, when setup.sh runs, then it writes the lock workflow and the
# clean-up workflow to .github/workflows/, each the same as its template.
# The files are factory-lock.yml and factory-cleanup.yml, the templates' names. A repo that has .github/ with
# another workflow, but neither of these, gets them too, and keeps its own.
# Given a repo that already has a file with either name in .github/workflows/, when setup.sh runs, then it leaves
# that file unchanged and says it kept it. Each name on its own, so the other one still gets added. "Says it kept
# it": a line of the output says "kept" and names the file. An empty file counts as a file.
# Each case starts from the saved new repo.
source "$(dirname "$0")/../lib/factory.sh"
T="$ROOT/skills/shape/templates"
fx_new_repo
fx_save new

for layout in none other; do
  ( fx_restore new
    if [ "$layout" = other ]; then
      mkdir -p "$WORK/.github/workflows"
      printf 'name: ci\n' > "$WORK/.github/workflows/ci.yml"
    else
      [ ! -e "$WORK/.github" ] || fail "setup: the new repo already has .github"
    fi
    fx_setup
    expect_status 0
    for f in factory-lock.yml factory-cleanup.yml; do
      cmp -s "$T/$f" "$WORK/.github/workflows/$f" || fail "setup.sh didn't write .github/workflows/$f as its template"
    done
    if [ "$layout" = other ]; then
      [ "$(cat "$WORK/.github/workflows/ci.yml")" = "name: ci" ] || fail "setup.sh changed the repo's own ci.yml"
    fi
  ) || { echo "with .github: $layout" >&2; exit 1; }
done

for mine in factory-lock.yml factory-cleanup.yml; do
  for content in "name: my own $mine" ""; do
    ( fx_restore new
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
