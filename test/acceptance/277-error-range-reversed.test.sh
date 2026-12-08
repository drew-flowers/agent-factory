#!/usr/bin/env bash
# #277: A range whose start is after its end is an error: exit 2, with the reason, and claude doesn't run.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/277-lib.sh"
fx_text skill.md 'One.' 'Two.' 'Three.' 'Four.' 'Five.'
fx_answer none
for r in 4-2 5-1 2-01; do
  audit_run "skill.md:$r"
  expect_error skill.md
  [ ! -f "$FX/claude-stdin" ] || fail "claude ran for skill.md:$r"
done
audit_run skill.md:3-3
expect_status 0
exit 0
