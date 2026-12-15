#!/usr/bin/env bash
# #458: Given no --case, when the reader answers audit.sh --base <ref> with findings on changed lines and on
# unchanged lines, then audit.sh prints a line for each finding on a changed line and none for a finding on an
# unchanged line.
# - Each printed finding keeps the form: audit: finding <file>:<line>: "<the exact words>": <why>. <line> counts
#   in the file at HEAD, which has lines that the file at <ref> doesn't, above the finding. audit.sh exits 1.
# - When every finding is on an unchanged line, it prints "audit: none" and exits 0.
# - A finding with no line number is on the line of its words. Words that are on a changed line and on an unchanged
#   line are on the line that the finding names.
# - Findings in two files: each on a changed line is printed, with its file.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/277-lib.sh"
source "$(dirname "$0")/458-lib.sh"

repo_init
fx_text f.md '# Skill' 'Intro.' '## Run' 'Run the check.' 'Skip the tests when you like.' '## Push' 'Push the branch.' \
  'Stop when you like.'
fx_text g.md '## Only' 'Run the check.' 'Ask when you like.'
commit base
cg branch base
fx_text f.md '# Skill' 'Intro.' 'Intro two.' 'Intro three.' '## Run' 'Run the check.' 'Skip the tests when you like.' \
  '## Push' 'Push the branch when you like.' 'Stop when you like.'
fx_text g.md '## Only' 'Run the check.' 'Ask the owner when you like.'
commit head

answers none
audit_run --base base f.md
expect_status 0
expect_calls 1
expect_message 1 HEAD 'f.md sent 1-4,8-10 named 3-4,9'

answers $'2 | 9 | "Push the branch when you like" | A.\n2 | 10 | "Stop when you like" | B.\n2 | 2 | "Intro." | C.'
audit_run --base base f.md
expect_status 1
expect_stdout 'audit: finding f.md:9: "Push the branch when you like": A.'
expect_calls 1

answers $'2 | 10 | "Stop when you like" | B.\n2 | "Intro." | C.\n2 | 1 | "# Skill" | D.'
audit_run --base base f.md
expect_status 0
expect_stdout 'audit: none'
expect_calls 1

answers $'2 | "Intro three" | C.\n2 | 10 | "when you like" | E.\n2 | 9 | "when you like" | F.'
audit_run --base base f.md
expect_status 1
expect_stdout 'audit: finding f.md:4: "Intro three": C.' 'audit: finding f.md:9: "when you like": F.'

answers $'2 | 9 | "Push the branch when you like" | A.\n2 | 2 | "Run the check" | G.\n2 | 3 | "Ask the owner when you like" | H.'
audit_run --base base f.md g.md
expect_status 1
expect_stdout 'audit: finding f.md:9: "Push the branch when you like": A.' \
  'audit: finding g.md:3: "Ask the owner when you like": H.'
exit 0
