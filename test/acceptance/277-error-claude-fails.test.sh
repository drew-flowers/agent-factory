#!/usr/bin/env bash
# #277: When claude exits non-zero, audit.sh exits 2 and says why, even when claude printed an answer.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/277-lib.sh"
fx_text skill.md 'Run the check.'
for st in 1 3 127; do
  echo "$st" > "$FX/claude-exit"
  fx_answer none
  audit_run skill.md
  expect_error
  claude_ran
done
exit 0
