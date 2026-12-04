#!/usr/bin/env bash
# #59: Given a repo with no .github/workflows/, when setup.sh runs, then it writes the lock workflow and the
# clean-up workflow to .github/workflows/, each the same as its template.
# The files are factory-lock.yml and factory-cleanup.yml, the templates' names. A repo that has .github/ with
# another workflow, but neither of these, gets them too, and keeps its own.
source "$(dirname "$0")/../lib/factory.sh"
T="$ROOT/skills/shape/templates"
for layout in none other; do
  ( source "$(dirname "$0")/../lib/factory.sh"
    fx_new_repo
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
exit 0
