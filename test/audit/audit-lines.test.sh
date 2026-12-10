#!/usr/bin/env bash
# audit.sh picks the line that the model names in cases the #325 tests don't cover: a quote that matches only with
# its Markdown marks dropped, and the same words in two files.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/../acceptance/277-lib.sh"
source "$(dirname "$0")/../acceptance/325-lib.sh"

fx_text skill.md '**Skip** the tests.' 'Run the check.' 'Skip the `tests`.'
answers '2 | 3 | "Skip the tests" | Why.'
audit_run skill.md
expect_status 1
expect_stdout 'audit: finding skill.md:3: "Skip the tests": Why.'
expect_calls 1

fx_text one.md 'Run the check.' 'Push.'
fx_text two.md 'Skip it.' 'Run the check.'
answers '2 | 2 | "Run the check" | Why.'
audit_run one.md two.md
expect_status 1
expect_stdout 'audit: finding two.md:2: "Run the check": Why.'
answers '2 | 1 | "Run the check" | Why.'
audit_run one.md two.md
expect_status 1
expect_stdout 'audit: finding one.md:1: "Run the check": Why.'
exit 0
