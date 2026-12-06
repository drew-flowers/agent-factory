#!/usr/bin/env bash
# shellcheck disable=SC2034 # expect_status, from the sourced library, reads STATUS.
# #104: Given a CLAUDE.md with text and no "## Factory" section, when setup.sh runs, then the file keeps its text.
# One blank line and then "## Factory" follow the text.
# Cases: text that ends in a newline, and text whose last line has no newline. Either way the text's lines come
# first, unchanged, then exactly one empty line, then the line "## Factory".
source "$(dirname "$0")/../lib/factory.sh"
# case_ <name> <printf format for the text>
case_() {
  ( source "$(dirname "$0")/../lib/factory.sh"
    fx_new_repo
    # shellcheck disable=SC2059 # the format is the test's own text.
    printf "$2" > "$WORK/CLAUDE.md"
    fx_setup
    expect_status 0
    got=(); while IFS= read -r l || [ -n "$l" ]; do got+=("$l"); done < "$WORK/CLAUDE.md"
    want=("# My project" "" "Some notes about it." "" "## Factory")
    for i in 0 1 2 3 4; do
      [ "${got[$i]-<none>}" = "${want[$i]}" ] \
        || fail "line $((i + 1)) of CLAUDE.md is '${got[$i]-<none>}', not '${want[$i]}': $(cat "$WORK/CLAUDE.md")"
    done
  ) || { echo "case: $1" >&2; exit 1; }
}
case_ "ends in a newline" '# My project\n\nSome notes about it.\n'
case_ "no newline at the end" '# My project\n\nSome notes about it.'
exit 0
