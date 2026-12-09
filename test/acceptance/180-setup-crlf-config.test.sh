#!/usr/bin/env bash
# #180: setup.sh reads a .factory/config whose lines end in CR LF, as one saved on Windows has, the same as one
# whose lines end in LF: DOCS_DIR=design puts the docs in design/, and no path that setup.sh makes has a CR in it.
source "$(dirname "$0")/../lib/factory.sh"
fx_new_repo
mkdir -p "$WORK/.factory"
{ cat "$ROOT/skills/shape/templates/config"; echo "DOCS_DIR=design"; } | awk '{ printf "%s\r\n", $0 }' \
  > "$WORK/.factory/config"
grep -q $'^DOCS_DIR=design\r$' "$WORK/.factory/config" || fail "setup: the config has no CR LF line"
fx_setup
expect_status 0
for f in design/README.md design/roadmap.md docs/specs/.gitkeep docs/adrs/.gitkeep; do
  [ -f "$WORK/$f" ] || fail "setup.sh didn't create $f"
done
cr="$(cd "$WORK" && find . -name $'*\r*')"
[ -z "$cr" ] || fail "setup.sh made paths with a CR in them: $cr"
exit 0
