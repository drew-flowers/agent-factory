#!/usr/bin/env bash
# #644: setup.sh --check prints "setting <NAME>" for each setting that the template config names and the
# project's config doesn't. A line names a setting when it is optional white space, an optional #, optional
# white space, the name and =.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/104-lib.sh"
source "$(dirname "$0")/644-lib.sh"
fresh_project

names="$(sed -nE 's/^[[:space:]]*#?[[:space:]]*([A-Za-z_][A-Za-z0-9_]*)=.*/\1/p' \
  "$ROOT/skills/shape/templates/config" | LC_ALL=C sort -u)"
for s in AUTO_MERGE BASE_BRANCH KEEP_FILES PARALLEL; do
  grep -qx "$s" <<<"$names" || fail "the template config doesn't name $s"
done

# without <NAME>: the fresh project, with no config line that names <NAME>.
without() {
  fx_restore fresh
  grep -vE "^[[:space:]]*#?[[:space:]]*$1=" "$WORK/.factory/config" > "$FX/config"
  cp "$FX/config" "$WORK/.factory/config"
}

for s in $names; do
  ( without "$s"; check_says "setting $s" ) || { echo "without $s" >&2; exit 1; }
done

for line in 'DOCS_DIR=docs' '#DOCS_DIR=docs' $' \t# \tDOCS_DIR=docs'; do
  ( without DOCS_DIR; config_add "$line"; check_says ) || { echo "named by: $line" >&2; exit 1; }
done

for line in '# set DOCS_DIR=docs' '## DOCS_DIR=docs' '# DOCS_DIR = docs' 'MY_DOCS_DIR=docs'; do
  ( without DOCS_DIR; config_add "$line"; check_says "setting DOCS_DIR" ) \
    || { echo "not named by: $line" >&2; exit 1; }
done
exit 0
