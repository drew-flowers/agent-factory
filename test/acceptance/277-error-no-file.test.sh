#!/usr/bin/env bash
# #277: A file that doesn't exist is an error: exit 2, with the reason, and claude doesn't run. So is a folder.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/277-lib.sh"
fx_text skill.md 'Run the check.'
fx_answer none
audit_run missing.md
expect_error missing.md
[ ! -f "$FX/claude-stdin" ] || fail "claude ran for a file that doesn't exist"
audit_run skill.md missing.md
expect_error missing.md
audit_run missing.md:1-2
expect_error missing.md
mkdir -p "$CO/folder.md"
audit_run folder.md
expect_error folder.md
exit 0
