#!/usr/bin/env bash
# #596: what a refactor issue's PR does to ACCEPTANCE_DIR. A change to a named test, a path in backticks in the
# "## Locked tests" section of the issue's body, goes to the owner, into a milestone branch too. An add, change, move
# or removal of any other file there, or a move from a path that isn't named, is refused, and the reason names it.
source "$(dirname "$0")/596-lib.sh"
NEW=test/acceptance/3.test.sh
ODD='test/acceptance/a b é.test.sh'
# A file whose name holds a newline, with a named path as one of its lines.
NL=$'test/acceptance/x\ntest/acceptance/1.test.sh'

edit() { gc_file "$T1" 'exit 0 # one, renamed'; }
add() { gc_file "$NEW" 'exit 0'; }
drop() { rm "$WORK/$T1"; }
move() { mv "$WORK/$T1" "$WORK/$NEW"; }
move_in() { mv "$WORK/tool.sh" "$WORK/$NEW"; }
move_out() { mv "$WORK/$T1" "$WORK/one.sh"; }
helper() { gc_file "$HELPER" '# other helpers'; }
odd() { gc_file "$ODD" 'exit 0'; }
two() { gc_file "$T1" 'exit 0 # 1'; gc_file "$T2" 'exit 0 # 2'; }
newline() { mkdir -p "$WORK/test/acceptance/x"$'\n'"test/acceptance"; printf 'exit 0\n' > "$WORK/$NL"; }

rf_repo
for c in edit add drop move move_in move_out helper odd two newline; do rf_head "$c" "$c"; done
gc_save

# owner <head> <body> <file>...: the PR goes to the owner, with a reason that names each file.
owner() {
  local head="$1" body="$2"
  shift 2
  ( rf_pr "$head" milestone-2 start "$body"; fx_gate 9; rf_owner "$@" ) || { echo "in the case: $head" >&2; exit 1; }
}
# refused <case> <head> <body> <file>: the PR is refused, with a reason that names <file>.
refused() {
  ( rf_pr "$2" milestone-2 start "$3"; fx_gate 9; rf_refused "$4" ) || { echo "in the case: $1" >&2; exit 1; }
}

# A named test.
owner edit "$(rf_body "$T1")" "$T1"
owner add "$(rf_body "$NEW")" "$NEW"
owner drop "$(rf_body "$T1")" "$T1"
owner move "$(rf_body "$T1" "$NEW")" "$T1" "$NEW"
owner move_out "$(rf_body "$T1")" "$T1"
owner helper "$(rf_body "$HELPER")" "$HELPER"
owner odd "$(rf_body "$ODD")" "$ODD"
owner two "$(printf '## Locked tests\r\n`%s` and ``%s``\r\n' "$T1" "$T2")" "$T1" "$T2"
owner edit "$(printf '## Locked tests\n### The first\n- ` %s `\n---\nfooter\n' "$T1")" "$T1"

# A file that isn't a named test.
refused "no section" edit "" "$T1"
refused "add" add "$(rf_body "$T1")" "$NEW"
refused "drop" drop "$(rf_body "$T2")" "$T1"
refused "helper" helper "$(rf_body "$T1")" "$HELPER"
refused "one of two" two "$(rf_body "$T1")" "$T2"
refused "move to a path that isn't named" move "$(rf_body "$T1")" "$NEW"
refused "move from a path that isn't named" move "$(rf_body "$NEW")" "$T1"
refused "move in from a path that isn't named" move_in "$(rf_body "$NEW")" tool.sh
refused "no backticks" edit "$(printf '## Locked tests\n- %s\n' "$T1")" "$T1"
refused "another section" edit "$(printf '## Touches\n- `%s`\n## Locked tests\nnone\n' "$T1")" "$T1"
refused "after the section" edit "$(printf '## Locked tests\nnone\n## Docs\n- `%s`\n' "$T1")" "$T1"
refused "after a thematic break" edit "$(printf '## Locked tests\nnone\n\n---\n`%s`\n' "$T1")" "$T1"
refused "a part of the path" edit "$(rf_body acceptance/1.test.sh "$T1.bak")" "$T1"
refused "a pattern" edit "$(rf_body 'test/acceptance/*' 'test/acceptance/.\.test\.sh')" "$T1"
refused "a folder" edit "$(rf_body test/acceptance/)" "$T1"
refused "a newline in the name" newline "$(rf_body "$T1")" "test/acceptance/x"
exit 0
