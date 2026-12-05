#!/usr/bin/env bash
# shellcheck disable=SC2034 # expect_status, from the sourced library, reads STATUS.
# #104: Given a .factory/config that sets DOCS_DIR=documentation, and a shell folder, when setup.sh runs, then it
# writes documentation/README.md and documentation/roadmap.md. It writes nothing in the shell folder.
# "A shell folder" is a folder outside the repo. The shell sets DOCS_DIR, SPECS_DIR and ADRS_DIR to it before
# setup.sh runs. The config comes from the template, so it sets only DOCS_DIR.
source "$(dirname "$0")/../lib/factory.sh"
fx_new_repo
mkdir -p "$WORK/.factory" "$FX/shell"
{ cat "$ROOT/skills/shape/templates/config"; echo "DOCS_DIR=documentation"; } > "$WORK/.factory/config"
export DOCS_DIR="$FX/shell" SPECS_DIR="$FX/shell" ADRS_DIR="$FX/shell"
fx_setup
expect_status 0
for f in documentation/README.md documentation/roadmap.md; do
  [ -f "$WORK/$f" ] || fail "setup.sh didn't write $f"
done
[ -z "$(cd "$FX/shell" && find . -mindepth 1)" ] \
  || fail "setup.sh wrote in the shell folder: $(cd "$FX/shell" && find . -mindepth 1 | sort)"
exit 0
