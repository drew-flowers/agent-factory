#!/usr/bin/env bash
# #325: A finding whose reason holds `" |` is read, and printed with its whole reason.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/277-lib.sh"
source "$(dirname "$0")/325-lib.sh"
fx_text skill.md 'Run the check.' 'Skip the tests when you like.'
answers '2 | "Skip the tests when you like" | The words "when you like" | let the reader decide.'
audit_run skill.md
expect_status 1
expect_stdout 'audit: finding skill.md:2: "Skip the tests when you like": The words "when you like" | let the reader decide.'
expect_calls 1
answers '2 | 2 | "Skip the tests" | It says "skip" | and "like" | twice.'
audit_run skill.md
expect_status 1
expect_stdout 'audit: finding skill.md:2: "Skip the tests": It says "skip" | and "like" | twice.'
expect_calls 1
answers '2 | "Skip the tests" | Ends with a quote " |'
audit_run skill.md
expect_status 1
expect_stdout 'audit: finding skill.md:2: "Skip the tests": Ends with a quote " |'
exit 0
