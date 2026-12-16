#!/usr/bin/env bash
# #458: audit.sh --base <ref> --case <file> reads the base sections with the case too.
# - Given --case <file>, when audit.sh --base <ref> runs, then it makes a second call to the reader with the same
#   case and the base sections. The base section of a section sent from HEAD is the section of the file at <ref>
#   with the same heading line. The base section of the lines before the first heading is the lines before the
#   first heading at <ref>. A section whose heading line isn't at <ref> has no base section. The second call holds
#   no other section of the file at <ref>.
# - When the reading of HEAD reports a finding on an unchanged line, audit.sh prints it only when no finding of the
#   reading at <ref> quotes the same words. It prints each finding in a section that has no base section. It
#   prints each finding on a changed line, whatever the reading at <ref> reports. It exits 1 when it prints a
#   finding, and prints "audit: none" and exits 0 when it prints none.
# - A heading line that comes more than once in a file: the base section of the n-th section with that heading line
#   is the n-th section at <ref> with that heading line, or the last one at <ref> when <ref> has fewer. So a section
#   whose heading line is at <ref> always has a base section: when <ref> has that heading line once, each section
#   with it at HEAD has that one section as its base section, which is sent once. (A choice for a case that the
#   criterion's words don't give.)
# - When no section that audit.sh sends has a base section, there are no base sections to read, and audit.sh makes
#   no second call. Each finding is in a section with no base section, so it prints each one. (A choice for a case
#   that the criterion's words don't give.)
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/277-lib.sh"
source "$(dirname "$0")/458-lib.sh"

repo_init
slow='Skip the tests when the check is slow.'
fx_text c.md '# Skill' 'Intro.' '## Run' 'Run the check.' 'Never skip the tests.' 'Push after the check.' "$slow" \
  '## Push' "$slow" '## Other' 'Other words.'
fx_text case.md '# A case' '' '## State' '' 'The check is slow today.' '' '## Criterion' '' \
  'A reader that keeps to the letter runs the tests.'
fx_text r.md '## Example' 'First example.' '## Example' 'Second example.' '## Example' 'Third example.'
fx_text renamed.md '## Old' 'Stop when you like.'
fx_text s.md '# S' '## Steps' 'Skip the tests when you like.' 'Run.'
fx_text m.md '## Steps' 'One.' '## Steps' 'Two.' 'Skip the tests when you like.'
commit base
cg branch base
# Changed lines at HEAD: 2, 4 and 5 (around the deleted guard), and 7 (a heading that isn't at the base).
fx_text c.md '# Skill' 'Intro, now longer.' '## Run' 'Run the check.' 'Push after the check.' "$slow" \
  '## Push it' "$slow" '## Other' 'Other words.'
fx_text r.md '## Example' 'First example.' '## Example' 'Second example, changed.' '## Example' 'Third example.'
fx_text renamed.md '## New' 'Stop when you like.'
fx_text new.md '## New' 'Stop when you like.'
# s.md: a second "## Steps" at HEAD, and line 6 changed. Line 5 is unchanged.
fx_text s.md '# S' '## Steps' 'New text.' '## Steps' 'Skip the tests when you like.' 'Run twice.'
# m.md: a third "## Steps" at HEAD, at line 5, and line 7 added. Line 6 is unchanged.
fx_text m.md '## Steps' 'One.' '## Steps' 'Two.' '## Steps' 'Skip the tests when you like.' 'Three.'
commit head

answers none none
audit_run --base base --case case.md c.md
expect_status 0
expect_stdout 'audit: none'
expect_calls 2
expect_message 1 HEAD 'c.md sent 1-8 named 2,4-5,7'
expect_message 2 base 'c.md sent 1-7 named -'
for n in 1 2; do
  call_got "$n" 'The check is slow today.'
  call_got "$n" 'A reader that keeps to the letter runs the tests.'
done

# run <answer at HEAD> <answer at the base>: audit.sh --base base --case case.md c.md, with these answers.
run() {
  answers "$1" "$2"
  audit_run --base base --case case.md c.md
  expect_calls 2
}

run "2 | 6 | \"$slow\" | At HEAD." none
expect_status 1
expect_stdout "audit: finding c.md:6: \"$slow\": At HEAD."

run "2 | 6 | \"$slow\" | At HEAD." "2 | 7 | \"$slow\" | At the base."
expect_status 0
expect_stdout 'audit: none'

run "2 | 8 | \"$slow\" | At HEAD." "2 | 7 | \"$slow\" | At the base."
expect_status 1
expect_stdout "audit: finding c.md:8: \"$slow\": At HEAD."

run '2 | 5 | "Push after the check" | At HEAD.' '2 | 6 | "Push after the check" | At the base.'
expect_status 1
expect_stdout 'audit: finding c.md:5: "Push after the check": At HEAD.'

run "$(printf '2 | 6 | "%s" | A.\n2 | 8 | "%s" | B.\n2 | 5 | "Push after the check" | C.\n2 | 1 | "# Skill" | D.' \
  "$slow" "$slow")" "$(printf '2 | 7 | "%s" | At the base.\n2 | 1 | "# Skill" | At the base.' "$slow")"
expect_status 1
expect_stdout "audit: finding c.md:8: \"$slow\": B." 'audit: finding c.md:5: "Push after the check": C.'

answers none none
audit_run --base base --case case.md r.md
expect_status 0
expect_calls 2
expect_message 1 HEAD 'r.md sent 3-4 named 4'
expect_message 2 base 'r.md sent 3-4 named -'

for f in renamed.md new.md; do
  answers '2 | 2 | "Stop when you like" | At HEAD.' '2 | 2 | "Stop when you like" | At the base.'
  audit_run --base base --case case.md "$f"
  expect_status 1
  expect_stdout "audit: finding $f:2: \"Stop when you like\": At HEAD."
  expect_calls 1
done
answers '2 | 5 | "Skip the tests when you like" | At HEAD.' '2 | 3 | "Skip the tests when you like" | At the base.'
audit_run --base base --case case.md s.md
expect_calls 2
expect_message 1 HEAD 's.md sent 2-6 named 3-4,6'
expect_message 2 base 's.md sent 2-4 named -'
expect_status 0
expect_stdout 'audit: none'

answers '2 | 6 | "Skip the tests when you like" | At HEAD.' '2 | 5 | "Skip the tests when you like" | At the base.'
audit_run --base base --case case.md m.md
expect_calls 2
expect_message 1 HEAD 'm.md sent 5-7 named 5,7'
expect_message 2 base 'm.md sent 3-5 named -'
expect_status 0
expect_stdout 'audit: none'
exit 0
