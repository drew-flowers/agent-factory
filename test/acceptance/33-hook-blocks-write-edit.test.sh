#!/usr/bin/env bash
# #33, #180: Given a locked checkout, when the Write or Edit tool targets a file in ACCEPTANCE_DIR, then the hook
# exits 2. Both an absolute path and one relative to the checkout.
# - A path with backslashes, as Windows gives it, counts as the same path with slashes: in a tool's file path and in
#   the cwd (#180).
# - The hook judges the checkout that the input's cwd names, which may be a worktree, not the one it runs from
#   (#180).
# - The hook reads a .factory/config whose lines end in CR LF, as one saved on Windows has, the same as one whose
#   lines end in LF: ACCEPTANCE_DIR has no CR at its end (#180).
# One fixture: the clone on branch issue-5-change, with test/acceptance/5.test.sh committed and the lock tag
# acceptance/5, and a worktree of the clone on main, which no lock covers. Each case is a row of the hook's table.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/33-lib.sh"
fx_repo main on
fx_locked_checkout 5
other="$FX/other"
g worktree add -q -b other "$other" origin/main
win() { local p="$1"; printf '%s' "${p//\//\\}"; }

for tool in Write Edit; do
  for path in "$WORK/test/acceptance/5.test.sh" "test/acceptance/5.test.sh" "$WORK/test/acceptance/new.test.sh"; do
    row 2 "$tool" "$path"
  done
done

row 2 Write 'test\acceptance\5.test.sh'
row 2 Edit "$(win "$WORK/test/acceptance/5.test.sh")"
row 2 Write "test/acceptance/5.test.sh" "$(win "$WORK")"
row 2 Write "test/acceptance/5.test.sh" "$WORK" "$other"
row 0 Write "test/acceptance/5.test.sh" "$other" "$WORK"
run_rows

awk '{ printf "%s\r\n", $0 }' "$WORK/.factory/config" > "$FX/config" && mv "$FX/config" "$WORK/.factory/config" \
  || fail "can't write the config"
grep -q $'^ACCEPTANCE_DIR=test/acceptance\r$' "$WORK/.factory/config" || fail "setup: the config has no CR LF line"
row 2 Write "test/acceptance/5.test.sh"
row 2 Write "$WORK/test/acceptance/5.test.sh"
run_rows
exit 0
