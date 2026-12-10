#!/usr/bin/env bash
# The test-lock hook judges the checkout that the input's cwd names, not CLAUDE_PROJECT_DIR, which Claude Code always
# sets to the project folder: an agent working in a worktree names the worktree as cwd. CLAUDE_PROJECT_DIR counts
# only when the input has no cwd.
# Each row runs the hook from $FX on a Write to test/acceptance/5.test.sh.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/../acceptance/33-lib.sh"
fx_repo main on
fx_locked_checkout 5
other="$FX/other"
g worktree add -q -b other "$other" origin/main

row 2 Write "test/acceptance/5.test.sh" "$WORK" "$FX" "$other"
row 0 Write "test/acceptance/5.test.sh" "$other" "$FX" "$WORK"
row 2 Write "test/acceptance/5.test.sh" - "$FX" "$WORK"
run_rows
exit 0
