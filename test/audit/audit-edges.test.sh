#!/usr/bin/env bash
# audit.sh on inputs that the #277 tests don't cover: several files in one call, words that a finding quotes across
# a line break or with other spaces, a file with bytes that aren't UTF-8 and with CRLF line ends, a last line with
# no newline, answers with spaces around them, and usage errors.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/../acceptance/277-lib.sh"

# Two files in one call: a finding names the file whose text holds its words, and claude runs once.
fx_text one.md 'Run the check.'
fx_text two.md 'Push the branch.' 'Skip the tests if you like.'
fx_answer '2 | "Skip the tests if you like" | The reader decides.'
audit_run one.md two.md:2-2
expect_status 1
expect_stdout 'audit: finding two.md:2: "Skip the tests if you like": The reader decides.'
claude_got "$CO/one.md"
claude_got_text 'Skip the tests if you like.'
claude_not_got_text 'Push the branch.'

# Words across a line break, or with other spaces, match the text, and the line is where they start.
fx_text wrap.md 'Run the check.' 'If the runner refuses to start' 'on this machine, go on.'
fx_answer '2 | "If the runner refuses to start on this machine" | The reader decides.'
audit_run wrap.md
expect_status 1
expect_stdout 'audit: finding wrap.md:2: "If the runner refuses to start on this machine": The reader decides.'
fx_answer '2 | "on  this   machine" | Spaces differ.'
audit_run wrap.md
expect_status 1
expect_stdout 'audit: finding wrap.md:3: "on  this   machine": Spaces differ.'

# Bytes that aren't UTF-8, and CRLF line ends: the bytes go to claude as they are, and the lines still count.
printf 'Caf\xe9 rules.\r\nSkip it when you like.\r\n' > "$CO/latin.md"
fx_answer '2 | "Skip it when you like" | The reader decides.'
audit_run latin.md
expect_status 1
expect_stdout 'audit: finding latin.md:2: "Skip it when you like": The reader decides.'
claude_got "$CO/latin.md"

# A last line with no newline: the range can end on it, and it goes to claude.
printf 'One.\nTwo, with no newline.' > "$CO/tail.md"
fx_answer none
audit_run tail.md:2-2
expect_status 0
claude_got_text 'Two, with no newline.'
claude_not_got_text 'One.'

# An answer with spaces and blank lines around it reads as the same answer.
fx_answer '' '  none  ' ''
audit_run one.md
expect_status 0
expect_stdout 'audit: none'
printf '2 | "Run the check" | Why.\r\n' > "$FX/claude-answer"
audit_run one.md
expect_status 1
expect_stdout 'audit: finding one.md:1: "Run the check": Why.'

# Usage errors: no file, --case with no file after it, two cases, and only --.
fx_answer none
for args in '' '--case' '--case one.md' '--case one.md --case one.md one.md' '--'; do
  read -r -a a <<< "$args"
  audit_run ${a[@]+"${a[@]}"}
  expect_error
done
# After --, an argument is a file, even --case.
fx_text --case 'Run the check.'
audit_run -- --case
expect_status 0
# A range that starts at line 0.
audit_run one.md:0-1
expect_error one.md
exit 0
