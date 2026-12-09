#!/usr/bin/env bash
# #325: When the quoted words are on more than one line of the text, a finding names the line that the model
# names, when that line holds the words. The line counts in the whole file, with a range too.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/277-lib.sh"
source "$(dirname "$0")/325-lib.sh"
fx_text skill.md 'Skip the tests when you like.' 'Run the check.' 'Skip the tests when you like.' 'Push.'
for l in 3 03 003; do
  answers "2 | $l | \"Skip the tests when you like\" | The reader decides."
  audit_run skill.md
  expect_status 1
  expect_stdout 'audit: finding skill.md:3: "Skip the tests when you like": The reader decides.'
done
answers '2 | 1 | "Skip the tests when you like" | The reader decides.'
audit_run skill.md
expect_status 1
expect_stdout 'audit: finding skill.md:1: "Skip the tests when you like": The reader decides.'
answers '2 | 3 | "Skip the tests when you like" | The reader decides.'
audit_run skill.md:1-3
expect_status 1
expect_stdout 'audit: finding skill.md:3: "Skip the tests when you like": The reader decides.'
answers '2 | 3 | "Skip the tests when you like" | The reader decides.'
audit_run skill.md:2-4
expect_status 1
expect_stdout 'audit: finding skill.md:3: "Skip the tests when you like": The reader decides.'
# Two findings on the two lines.
answers $'2 | 3 | "Skip the tests" | Second.\n2 | 1 | "Skip the tests" | First.'
audit_run skill.md
expect_status 1
expect_stdout 'audit: finding skill.md:3: "Skip the tests": Second.' 'audit: finding skill.md:1: "Skip the tests": First.'
exit 0
