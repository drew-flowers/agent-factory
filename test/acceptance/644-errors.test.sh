#!/usr/bin/env bash
# #644: setup.sh exits 2, prints the reason on stderr and changes no file when --check or --replace gets no git
# repo, a config that a shell can't run or, for --replace, no path, and when it gets another option.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/104-lib.sh"
source "$(dirname "$0")/644-lib.sh"
fresh_project
f=.factory/rules/bans.sh
mkdir "$FX/plain"
echo "a file" > "$FX/plain/file"

# errs <argument>...: setup.sh with these arguments exits 2 with a reason, and changes no file.
errs() {
  local before plain
  before="$(snapshot)"; plain="$(snapshot "$FX/plain")"
  setup_cli "$@"
  expect_status 2
  [ -s "$OUT.stderr" ] || fail "nothing on stderr"
  [ "$(snapshot)" = "$before" ] || fail "setup.sh changed the project"
  [ "$(snapshot "$FX/plain")" = "$plain" ] || fail "setup.sh changed the folder outside git"
  [ ! -e "$FX/.factory" ] && [ ! -e "$FX/missing" ] || fail "setup.sh wrote outside the project"
  no_gh
}

# One more line in a factory file, so that a --check or a --replace that runs would show it.
echo "# one more" >> "$WORK/$f"

for repo in "$FX/plain" "$FX/missing" "$FX/plain/file" ""; do
  ( errs --check "$repo" ) || { echo "--check '$repo'" >&2; exit 1; }
  ( errs --replace "$repo" "$f" ) || { echo "--replace '$repo'" >&2; exit 1; }
done
( errs --check ) || { echo "--check with no repo" >&2; exit 1; }
( errs --replace ) || { echo "--replace with no repo" >&2; exit 1; }
( errs --replace "$WORK" ) || { echo "--replace with no path" >&2; exit 1; }

for option in --list --help -n; do
  ( errs "$option" "$WORK" ) || { echo "the option $option" >&2; exit 1; }
done
( errs "$WORK" --dry-run ) || { echo "an option after the repo" >&2; exit 1; }

cp "$WORK/.factory/config" "$FX/config"
for line in 'if then' false; do
  cp "$FX/config" "$WORK/.factory/config"
  config_add "$line"
  ( errs --check "$WORK" ) || { echo "--check, config ends in: $line" >&2; exit 1; }
  ( errs --replace "$WORK" "$f" ) || { echo "--replace, config ends in: $line" >&2; exit 1; }
done
exit 0
