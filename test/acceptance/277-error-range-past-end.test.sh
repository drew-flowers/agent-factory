#!/usr/bin/env bash
# #277: A range past the end of the file is an error: exit 2, with the reason, and claude doesn't run. A range
# that ends on the last line isn't. A number too large for the shell is past the end too.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/277-lib.sh"
fx_text skill.md 'One.' 'Two.' 'Three.' 'Four.' 'Five.'
fx_answer none
for r in 4-6 6-6 6-9 1-99999999999999999999999 99999999999999999999-99999999999999999999; do
  audit_run "skill.md:$r"
  expect_error skill.md
  [ ! -f "$FX/claude-stdin" ] || fail "claude ran for skill.md:$r"
done
audit_run skill.md:5-5
expect_status 0
audit_run skill.md:1-5
expect_status 0
exit 0
