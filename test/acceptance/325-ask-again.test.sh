#!/usr/bin/env bash
# #325: When audit.sh can't read the model's first answer and can read its second, it asks once more, and exits as
# the second answer says.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/277-lib.sh"
source "$(dirname "$0")/325-lib.sh"
fx_text skill.md 'Run the check before you push.' 'Skip the tests when you like.'
bad=(
  ''
  'I found nothing worth reporting.'
  '2 | Skip the tests when you like | No quote marks.'
  '2 | "Skip the tests when you like"'
  '2 | "Skip the tests when you like" |'
  '2 | "" | Empty words.'
  $'none\n2 | "Skip the tests when you like" | A finding after none.'
  $'Here are the findings:\n2 | "Skip the tests when you like" | Why.'
  '2 | "Skip the test when you liked" | A word form that the text does not have.'
  '2 | "Ask the owner first" | Words that are nowhere.'
)
for a in "${bad[@]}"; do
  answers "$a" '2 | "Skip the tests when you like" | The reader decides.'
  audit_run skill.md
  expect_status 1
  expect_stdout 'audit: finding skill.md:2: "Skip the tests when you like": The reader decides.'
  expect_calls 2
  answers "$a" none
  audit_run skill.md
  expect_status 0
  expect_stdout 'audit: none'
  expect_calls 2
done
# An answer that isn't UTF-8, and one with a NUL.
answers none none
printf 'none\xff\n' > "$M/answer-1"
audit_run skill.md
expect_status 0
expect_stdout 'audit: none'
expect_calls 2
answers none '2 | "Skip the tests when you like" | Why.'
printf '2 | "Skip\0the tests" | Why.\n' > "$M/answer-1"
audit_run skill.md
expect_status 1
expect_stdout 'audit: finding skill.md:2: "Skip the tests when you like": Why.'
expect_calls 2
# The second call sends the text again.
cmp -s "$M/stdin-1" "$M/stdin-2" || grep -qF 'Skip the tests when you like.' "$M/stdin-2" ||
  fail "the second call didn't send the text"
# An answer that audit.sh can read gets one call.
answers none
audit_run skill.md
expect_status 0
expect_calls 1
exit 0
