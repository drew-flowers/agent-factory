#!/usr/bin/env bash
# #287: A mark inside a word isn't removed: "snakecase" doesn't match snake_case, and "ab" doesn't match a*b.
# Each such finding is an error: exit 2, and the reason names it.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/277-lib.sh"
fx_text skill.md 'Set snake_case names.' 'Compute a*b first.' 'Read the__file__now.'
for q in 'Set snakecase names' 'Compute ab first' 'Read thefilenow'; do
  fx_answer "2 | \"$q\" | Why."
  audit_run skill.md
  expect_error "$q"
done
fx_answer '2 | "Set snake_case names" | Why.'
audit_run skill.md
expect_status 1
expect_stdout 'audit: finding skill.md:1: "Set snake_case names": Why.'
exit 0
