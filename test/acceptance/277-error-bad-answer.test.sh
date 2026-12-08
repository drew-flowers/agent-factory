#!/usr/bin/env bash
# #277: An answer that audit.sh can't read is an error: exit 2, with the reason. An answer is either the line
# "none" or one finding a line, <standard> | "<the exact words>" | <why>.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/277-lib.sh"
fx_text skill.md 'Run the check before you push.'
bad=(
  ''
  'I found nothing worth reporting.'
  'Run the check | no quotes | why'
  '2 | "Run the check"'
  '2 | "Run the check" |'
  '2 | "" | Empty words.'
  $'none\n2 | "Run the check" | A finding after none.'
  $'Here are the findings:\n2 | "Run the check" | why'
)
for a in "${bad[@]}"; do
  if [ -z "$a" ]; then : > "$FX/claude-answer"; else printf '%s\n' "$a" > "$FX/claude-answer"; fi
  audit_run skill.md
  [ "$STATUS" = 2 ] || fail "answer '$a': expected exit 2, got $STATUS"
  expect_error
done
printf 'none\xff\n' > "$FX/claude-answer"
audit_run skill.md
expect_error
exit 0
