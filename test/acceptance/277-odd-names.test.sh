#!/usr/bin/env bash
# #277: File names with a space, a quote or a leading dash work as other names do, with a range and as a case.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/277-lib.sh"
names=('a b.md' "it's.md" 'say "hi".md' '-x.md' '--y.md' '-' 'sub dir/-z .md')
fx_answer '2 | "Skip it when you like" | The reader decides.'
for n in "${names[@]}"; do
  fx_text "$n" 'Run the check.' 'Skip it when you like.'
  audit_run "$n"
  expect_status 1
  expect_stdout "audit: finding $n:2: \"Skip it when you like\": The reader decides."
  claude_got "$CO/$n"
  audit_run "$n:2-2"
  expect_status 1
  expect_stdout "audit: finding $n:2: \"Skip it when you like\": The reader decides."
done
fx_answer none
for c in '-c.md' "c'q.md" 'c d.md'; do
  fx_text "$c" '## State' '' "The state of $c." '' '## Criterion' '' 'A criterion for the case.'
  audit_run --case "$c" 'a b.md'
  expect_status 0
  claude_got_text "The state of $c."
done
exit 0
