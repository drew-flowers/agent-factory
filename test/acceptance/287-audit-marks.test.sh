#!/usr/bin/env bash
# #287: audit.sh matches a finding's quote with the Markdown marks of the text ignored.
# - Each mark around a word, *x*, _x_, __x__ and `x`, is ignored when a quote has no marks. So is a mix of them on
#   one line, such as `human`, never `pass`.
# - A finding that quotes "Escalate when stuck" matches the line "**Escalate** when stuck": audit.sh prints the
#   finding with that line's number and the words as the model quoted them, and exits 1.
# - A quote that keeps the Markdown marks matches as it did before.
# - A mark inside a word isn't removed: "snakecase" doesn't match snake_case, and "ab" doesn't match a*b. Each such
#   finding is an error: exit 2, and the reason names it.
# - A quote whose words aren't in the text that audit.sh sent, even with the marks ignored, is still an error: exit
#   2, and the reason names the finding. Words outside a <from>-<to> range weren't sent.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/277-lib.sh"

# Marks ignored.
fx_text skill.md 'One *line* here.' 'Two _line_ here.' 'Three __line__ here.' 'Four `line` here.' \
  'The verdict is `human`, never `pass`.' 'Six **bold** and *it* and `code` here.'
# quoted <quote> <line>: a finding that quotes <quote> is printed with <line>.
quoted() {
  fx_answer "2 | \"$1\" | Why."
  audit_run skill.md
  expect_status 1
  expect_stdout "audit: finding skill.md:$2: \"$1\": Why."
}
quoted 'One line here' 1
quoted 'Two line here' 2
quoted 'Three line here' 3
quoted 'Four line here' 4
quoted 'human, never pass' 5
quoted 'Six bold and it and code here' 6

# Bold.
fx_text skill.md '# A skill' '' '**Escalate** when stuck.' 'Run the check.'
fx_answer '2 | "Escalate when stuck" | The reader decides when it is stuck.'
audit_run skill.md
expect_status 1
expect_stdout 'audit: finding skill.md:3: "Escalate when stuck": The reader decides when it is stuck.'

# Marks kept.
fx_text skill.md 'Run the check.' '**Escalate** when stuck.' 'The verdict is `human`, never `pass`.'
fx_answer '2 | "**Escalate** when stuck" | Why.' '2 | "`human`, never `pass`" | Why.'
audit_run skill.md
expect_status 1
expect_stdout 'audit: finding skill.md:2: "**Escalate** when stuck": Why.' \
  'audit: finding skill.md:3: "`human`, never `pass`": Why.'

# Marks inside words.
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

# Words that weren't sent.
fx_text skill.md '**Skip** the tests when you like.' 'Run the check.' 'Push the `branch`.'
fx_answer '2 | "Ask the owner first" | Words that are nowhere.'
audit_run skill.md
expect_error 'Ask the owner first'
fx_answer '2 | "Skip the tests when you like" | Words outside the range.'
audit_run skill.md:2-3
expect_error 'Skip the tests when you like'
fx_answer '2 | "Push the branches" | Not the same words.'
audit_run skill.md
expect_error 'Push the branches'
exit 0
