#!/usr/bin/env bash
# #277: With a fake claude that finds nothing, audit.sh <file> prints "audit: none" and exits 0.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/277-lib.sh"
fx_text skill.md '# A skill' '' 'Run the check before you push.'
fx_answer none
audit_run skill.md
expect_status 0
expect_stdout 'audit: none'
claude_ran
exit 0
