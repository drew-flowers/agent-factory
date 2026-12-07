#!/usr/bin/env bash
# #249: Given a new repo whose .factory/config sets DOCS_DIR, when setup.sh runs, then principles.md in that folder is
# the same as skills/shape/templates/principles.md, and setup.sh adds no docs/principles.md.
# The config is setup.sh's template with a line DOCS_DIR=<value>. The values: a plain folder, the same with a slash
# at the end, a folder in a folder, and a quoted name with a space. "The same": byte for byte.
for value in documentation documentation/ notes/docs "'my docs'"; do
  ( source "$(dirname "$0")/../lib/factory.sh"
    source "$(dirname "$0")/249-lib.sh"
    [ -s "$TEMPLATE" ] || fail "no skills/shape/templates/principles.md, or it's empty"
    fx_new_repo
    docs_dir_config "$value"
    dir="$(eval "printf '%s' $value")"
    fx_setup
    expect_status 0
    [ -f "$WORK/$dir/principles.md" ] || fail "setup.sh didn't add $dir/principles.md"
    cmp -s "$WORK/$dir/principles.md" "$TEMPLATE" \
      || fail "$dir/principles.md isn't the same as skills/shape/templates/principles.md"
    [ ! -e "$WORK/docs/principles.md" ] || fail "setup.sh added docs/principles.md, not only $dir/principles.md"
  ) || { echo "with DOCS_DIR=$value" >&2; exit 1; }
done
exit 0
