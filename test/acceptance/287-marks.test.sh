#!/usr/bin/env bash
# #287: Each mark around a word, *x*, _x_, __x__ and `x`, is ignored when a quote has no marks. So is a mix
# of them on one line, such as `human`, never `pass`.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/277-lib.sh"
fx_text skill.md 'One *line* here.' 'Two _line_ here.' 'Three __line__ here.' 'Four `line` here.' \
  'The verdict is `human`, never `pass`.' 'Six **bold** and *it* and `code` here.'
check() {
  fx_answer "2 | \"$1\" | Why."
  audit_run skill.md
  expect_status 1
  expect_stdout "audit: finding skill.md:$2: \"$1\": Why."
}
check 'One line here' 1
check 'Two line here' 2
check 'Three line here' 3
check 'Four line here' 4
check 'human, never pass' 5
check 'Six bold and it and code here' 6
exit 0
