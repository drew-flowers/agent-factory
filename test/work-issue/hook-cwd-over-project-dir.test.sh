#!/usr/bin/env bash
# The test-lock hook judges the checkout that the input's cwd names, not CLAUDE_PROJECT_DIR, which Claude Code always
# sets to the project folder: an agent working in a worktree names the worktree as cwd. CLAUDE_PROJECT_DIR counts
# only when the input has no cwd.
source "$(dirname "$0")/../lib/factory.sh"
fx_repo main on
fx_locked_checkout 5
other="$FX/other"
g worktree add -q -b other "$other" origin/main

# hook <CLAUDE_PROJECT_DIR> [cwd]: run the hook from $FX on a Write to test/acceptance/5.test.sh. Sets STATUS.
hook() {
  local input
  if [ $# -gt 1 ]; then
    input="$(jq -cn --arg c "$2" '{tool_name: "Write", tool_input: {file_path: "test/acceptance/5.test.sh"}, cwd: $c}')"
  else
    input='{"tool_name":"Write","tool_input":{"file_path":"test/acceptance/5.test.sh"}}'
  fi
  STATUS=0
  (cd "$FX" && printf '%s' "$input" | env -u ACCEPTANCE_DIR CLAUDE_PROJECT_DIR="$1" bash "$HOOK_SH") > "$OUT" 2>&1 \
    || STATUS=$?
}

hook "$other" "$WORK"
[ "$STATUS" = 2 ] || fail "CLAUDE_PROJECT_DIR an unlocked worktree, cwd the locked checkout: expected exit 2, got $STATUS"
hook "$WORK" "$other"
[ "$STATUS" = 0 ] || fail "CLAUDE_PROJECT_DIR the locked checkout, cwd an unlocked worktree: expected exit 0, got $STATUS"
hook "$WORK"
[ "$STATUS" = 2 ] || fail "no cwd, CLAUDE_PROJECT_DIR the locked checkout: expected exit 2, got $STATUS"
exit 0
