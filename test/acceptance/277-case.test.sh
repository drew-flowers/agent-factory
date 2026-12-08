#!/usr/bin/env bash
# #277: With --case <file>, claude receives the case's State and Criterion sections with the text. A case file
# with no "## State" section, or no "## Criterion" section, is an error that names the file.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/277-lib.sh"
fx_text skill.md 'Run the check before you push.'
fx_text case.md '# A case' '' '## State' '' 'The check is slow today.' '' '## Criterion' '' \
  'A reader that keeps to the letter runs the check.'
fx_answer none
audit_run --case case.md skill.md
expect_status 0
expect_stdout 'audit: none'
claude_got "$CO/skill.md"
claude_got_text 'The check is slow today.'
claude_got_text 'A reader that keeps to the letter runs the check.'
fx_text no-state.md '# A case' '' '## Criterion' '' 'A reader runs the check.'
fx_text no-criterion.md '# A case' '' '## State' '' 'The check is slow.'
fx_text statement.md '## Statement' '' 'The check is slow.' '' '## Criterion' '' 'A reader runs the check.'
fx_text deeper.md '### State' '' 'The check is slow.' '' '### Criterion' '' 'A reader runs the check.'
fx_text empty.md
for c in no-state.md no-criterion.md statement.md deeper.md empty.md; do
  audit_run --case "$c" skill.md
  expect_error "$c"
done
audit_run --case missing.md skill.md
expect_error missing.md
exit 0
