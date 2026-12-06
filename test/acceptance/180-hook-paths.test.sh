#!/usr/bin/env bash
# #180: The test-lock hook judges the checkout and the folder that the input's cwd names, with Windows paths too.
# - A path with backslashes, as Windows gives it, counts as the same path with slashes: in a tool's file path and in
#   the cwd.
# - The hook judges the checkout that the cwd names, which may be a worktree, not the one it runs from.
# - A relative path in a command counts from the cwd, which may be a folder inside the checkout.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/180-lib.sh"
fx180_locked
win() { printf '%s' "$1" | tr / '\\'; }

expect_hook 2 Write 'test\acceptance\5.test.sh'
expect_hook 2 Edit "$(win "$WORK/test/acceptance/5.test.sh")"
expect_hook_at 2 "$(win "$WORK")" Bash "rm test/acceptance/5.test.sh"
expect_hook_at 2 "$(win "$WORK")" Write "test/acceptance/5.test.sh"

# A worktree of the clone on main, which no lock covers.
other="$FX/other"
g worktree add -q -b other "$other" origin/main
hook_json "$(jq -cn --arg c "$WORK" '{tool_name: "Bash", tool_input: {command: "rm test/acceptance/5.test.sh"}, cwd: $c}')" "$other"
[ "$STATUS" = 2 ] || fail "run from an unlocked worktree, with the locked checkout as cwd: expected exit 2, got $STATUS"
hook_json "$(jq -cn --arg c "$other" '{tool_name: "Bash", tool_input: {command: "rm test/acceptance/5.test.sh"}, cwd: $c}')" "$WORK"
[ "$STATUS" = 0 ] || fail "run from the locked checkout, with an unlocked worktree as cwd: expected exit 0, got $STATUS"

expect_hook_at 2 "$WORK/test" Bash "rm acceptance/5.test.sh"
expect_hook_at 2 "$WORK/test/acceptance" Bash "echo x > 5.test.sh"
expect_hook_at 0 "$WORK/test" Bash "rm test/acceptance/5.test.sh"
expect_hook_at 0 "$WORK/test/acceptance" Bash "rm acceptance/5.test.sh"
exit 0
