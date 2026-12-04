#!/usr/bin/env bash
# shellcheck disable=SC2034 # expect_status, from the sourced library, reads STATUS.
# #91: Given a repo with no docs, when setup.sh runs, then it creates docs/README.md, docs/roadmap.md,
# docs/specs/.gitkeep and docs/adrs/.gitkeep. docs/README.md has the headings "## Specs", "## ADRs" and
# "## Terms". docs/roadmap.md has the heading "## Roadmap".
# "Has the heading": a line that is exactly the heading.
source "$(dirname "$0")/../lib/factory.sh"
fx_new_repo
fx_setup
expect_status 0
for f in docs/README.md docs/roadmap.md docs/specs/.gitkeep docs/adrs/.gitkeep; do
  [ -f "$WORK/$f" ] || fail "setup.sh didn't create $f"
done
for h in "## Specs" "## ADRs" "## Terms"; do
  grep -qxF "$h" "$WORK/docs/README.md" || fail "docs/README.md has no heading: $h"
done
grep -qxF "## Roadmap" "$WORK/docs/roadmap.md" || fail "docs/roadmap.md has no heading: ## Roadmap"
exit 0
