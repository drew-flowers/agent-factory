#!/usr/bin/env bash
# #287: A quote whose words aren't in the text that audit.sh sent, even with the marks ignored, is still an
# error: exit 2, and the reason names the finding. Words outside a <from>-<to> range weren't sent.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/277-lib.sh"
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
