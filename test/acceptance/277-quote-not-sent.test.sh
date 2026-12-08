#!/usr/bin/env bash
# #277: A finding whose quoted words aren't in the text that audit.sh sent is an error: exit 2, and the reason
# names the finding. Words from the file outside the range weren't sent.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/277-lib.sh"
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
exit 0
