#!/usr/bin/env bash
# shellcheck disable=SC2034 # expect_status, from the sourced library, reads STATUS.
# #91: Given a config that sets the 3 settings to other paths, then setup.sh creates the files under those paths,
# and nothing under docs/.
# The repo has a .factory/config before setup.sh runs, from the template with DOCS_DIR=design,
# SPECS_DIR=design/the specs (a space in the name) and ADRS_DIR=decisions. A second case sets only DOCS_DIR, so
# SPECS_DIR and ADRS_DIR keep their defaults.
source "$(dirname "$0")/../lib/factory.sh"
T="$ROOT/skills/shape/templates"
( source "$(dirname "$0")/../lib/factory.sh"
  fx_new_repo
  mkdir -p "$WORK/.factory"
  { cat "$T/config"; printf '%s\n' "DOCS_DIR=design" "SPECS_DIR='design/the specs'" "ADRS_DIR=decisions"; } \
    > "$WORK/.factory/config"
  fx_setup
  expect_status 0
  for f in design/README.md design/roadmap.md "design/the specs/.gitkeep" decisions/.gitkeep; do
    [ -f "$WORK/$f" ] || fail "setup.sh didn't create $f"
  done
  [ ! -e "$WORK/docs" ] || fail "setup.sh created docs/: $(cd "$WORK" && find docs)"
) || { echo "with all 3 settings" >&2; exit 1; }
( source "$(dirname "$0")/../lib/factory.sh"
  fx_new_repo
  mkdir -p "$WORK/.factory"
  { cat "$T/config"; echo "DOCS_DIR=design"; } > "$WORK/.factory/config"
  fx_setup
  expect_status 0
  for f in design/README.md design/roadmap.md docs/specs/.gitkeep docs/adrs/.gitkeep; do
    [ -f "$WORK/$f" ] || fail "setup.sh didn't create $f"
  done
  [ ! -e "$WORK/docs/README.md" ] || fail "setup.sh created docs/README.md"
) || { echo "with DOCS_DIR only" >&2; exit 1; }
exit 0
