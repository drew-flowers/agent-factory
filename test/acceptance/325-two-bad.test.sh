#!/usr/bin/env bash
# #325: When audit.sh can't read the model's first two answers, it exits 2, with the reason on standard error and
# nothing on standard output.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/277-lib.sh"
source "$(dirname "$0")/325-lib.sh"
fx_text skill.md 'Run the check before you push.' 'Skip the tests when you like.'
bad=(
  ''
  'I found nothing worth reporting.'
  '2 | Skip the tests when you like | No quote marks.'
  '2 | "Skip the tests when you like" |'
  '2 | "Ask the owner first" | Words that are nowhere.'
)
for a in "${bad[@]}"; do
  for b in "${bad[@]}"; do
    answers "$a" "$b" '2 | "Skip the tests when you like" | A third answer.'
    audit_run skill.md
    expect_error
    expect_calls 2
  done
done
answers none none
printf 'none\xff\n' > "$M/answer-1"
printf 'none\xfe\n' > "$M/answer-2"
audit_run skill.md
expect_error
exit 0
