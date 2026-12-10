#!/usr/bin/env bash
# #277: Given claude's answer, when audit.sh runs, then it prints what the answer finds, or fails clearly:
# - with a fake claude that finds nothing, audit.sh <file> prints "audit: none" and exits 0.
# - with a fake claude that finds two traps, audit.sh prints one finding line for each, with the file, the line,
#   the exact words and why, and exits 1.
# - a finding whose quoted words aren't in the text that audit.sh sent is an error: exit 2, and the reason names
#   the finding. Words from the file outside the range weren't sent.
# - an answer that audit.sh can't read is an error: exit 2, with the reason. An answer is either the line "none" or
#   one finding a line, <standard> | "<the exact words>" | <why>.
# - when claude exits non-zero, audit.sh exits 2 and says why, even when claude printed an answer.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/277-lib.sh"
fx_text skill.md '# A skill' '' 'Run the check before you push.'
fx_answer none
audit_run skill.md
expect_status 0
expect_stdout 'audit: none'
claude_ran

fx_text skill.md '# A skill' '' 'Run the check before you push.' '' 'If the check is slow, try to skip it.' \
  'Use your judgement on the rest.'
fx_answer '2 | "If the check is slow" | The reader decides when the check is slow, and then skips it.' \
  '3 | "try to" | A hedge makes the rule optional.'
audit_run skill.md
expect_status 1
expect_stdout 'audit: finding skill.md:5: "If the check is slow": The reader decides when the check is slow, and then skips it.' \
  'audit: finding skill.md:5: "try to": A hedge makes the rule optional.'
fx_answer '2 | "Use your judgement" | The reader decides.' '2 | "Run the check" | Not a trap, but quoted.'
audit_run skill.md
expect_status 1
expect_stdout 'audit: finding skill.md:6: "Use your judgement": The reader decides.' \
  'audit: finding skill.md:3: "Run the check": Not a trap, but quoted.'

fx_text skill.md 'Skip the tests when you are in a hurry.' 'Run the check.' 'Push the branch.'
fx_answer '2 | "Ask the owner first" | Words that are nowhere.'
audit_run skill.md
expect_error 'Ask the owner first'
fx_answer '2 | "Skip the tests when you are in a hurry" | Words outside the range.'
audit_run skill.md:2-3
expect_error 'Skip the tests when you are in a hurry'
fx_answer '2 | "Run the check" | Words that are there.' '2 | "Run the checks" | Words that are not.'
audit_run skill.md
expect_error 'Run the checks'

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

fx_text skill.md 'Run the check.'
for st in 1 3 127; do
  echo "$st" > "$FX/claude-exit"
  fx_answer none
  audit_run skill.md
  expect_error
  claude_ran
done
exit 0
