#!/usr/bin/env bash
# #513: with --case, audit.sh asks the base about a finding on an unchanged line before it prints it.
# - Given --case, a finding of the reading at HEAD on an unchanged line, and no finding of the reading at <ref> that
#   quotes the same words, audit.sh makes one more call to the reader. The call sends the case and the base section
#   that holds the line, and asks whether the quoted words break a standard or the case at <ref>.
# - When that call answers that the words are a trap at <ref>, audit.sh doesn't print the finding. When it answers
#   that they are no trap at <ref>, audit.sh prints the finding.
# - A finding on a changed line, a finding in a section with no base section, and a finding of a run with no --case
#   cause no extra call.
# - Several such findings in one run: one extra call for each, and each finding as its own call answers.
# - When the extra call fails, or its answer can't be read after the retries that audit.sh makes today (it asks once
#   more), audit.sh exits 2 and names the cause.
# The extra call answers in the form of every answer of the reader: a finding that quotes the words when they are a
# trap, and none when they aren't.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/277-lib.sh"
source "$(dirname "$0")/458-lib.sh"

repo_init
skip='Skip the tests when the check is slow.'
stop='Stop when you like.'
fx_text a.md '# Skill' 'Intro.' '## Run' 'Run the check.' "$skip" "$stop" '## Push' 'Push when you like.' \
  'Push after the check.'
fx_text case.md '# A case' '' '## State' '' 'The check is slow today.' '' '## Criterion' '' \
  'A reader that keeps to the letter runs the tests.'
commit base
cg branch base
# Changed lines at HEAD: 4, and 7 (a heading that isn't at the base, so lines 7 to 9 have no base section).
# Lines 5 and 6 are unchanged, in the section "## Run", which has a base section: lines 3 to 6 at the base.
fx_text a.md '# Skill' 'Intro.' '## Run' 'Run the check now.' "$skip" "$stop" '## Pushing' 'Push when you like.' \
  'Push after the check.'
commit head
base_run="$(printf '## Run\nRun the check.\n%s\n%s\n' "$skip" "$stop")"

at_head() { printf '2 | %s | "%s" | At HEAD.' "$1" "$2"; }
at_base() { printf '2 | %s | "%s" | At the base.' "$1" "$2"; }

# The finding on unchanged line 5, and no finding at the base: a third call, with the case and the base section.
answers "$(at_head 5 "$skip")" none "$(at_base 5 "$skip")"
audit_run --base base --case case.md a.md
expect_calls 3
expect_status 0
expect_stdout 'audit: none'
call_got 3 'The check is slow today.'
call_got 3 'A reader that keeps to the letter runs the tests.'
call_got 3 "$base_run"
call_got 3 "$(cat "$ROOT/skills/audit/standards.md")"
! grep -qF 'Run the check now.' "$B/stdin-3" || fail "call 3 holds the section at HEAD"
! grep -qF 'Push when you like.' "$B/stdin-3" || fail "call 3 holds a section that isn't the line's base section"

# The third call answers that the words are no trap at the base: audit.sh prints the finding.
answers "$(at_head 5 "$skip")" none none
audit_run --base base --case case.md a.md
expect_calls 3
expect_status 1
expect_stdout "audit: finding a.md:5: \"$skip\": At HEAD."

# No extra call: a finding on a changed line, and a finding in a section with no base section.
answers "$(printf '%s\n%s' "$(at_head 4 'Run the check now.')" "$(at_head 8 'Push when you like.')")" none \
  "$(at_base 5 "$skip")"
audit_run --base base --case case.md a.md
expect_calls 2
expect_status 1
expect_stdout 'audit: finding a.md:4: "Run the check now.": At HEAD.' \
  'audit: finding a.md:8: "Push when you like.": At HEAD.'

# No extra call with no --case: the run prints no finding on an unchanged line, and makes one call.
answers "$(at_head 5 "$skip")" "$(at_base 5 "$skip")"
audit_run --base base a.md
expect_calls 1
expect_status 0
expect_stdout 'audit: none'

# Two such findings: one extra call for each, in turn, and each printed as its own call answers.
two="$(printf '%s\n%s' "$(at_head 5 "$skip")" "$(at_head 6 "$stop")")"
answers "$two" none "$(at_base 5 "$skip")" none
audit_run --base base --case case.md a.md
expect_calls 4
expect_status 1
expect_stdout "audit: finding a.md:6: \"$stop\": At HEAD."
answers "$two" none none "$(at_base 6 "$stop")"
audit_run --base base --case case.md a.md
expect_calls 4
expect_status 1
expect_stdout "audit: finding a.md:5: \"$skip\": At HEAD."
answers "$two" none "$(at_base 5 "$skip")" "$(at_base 6 "$stop")"
audit_run --base base --case case.md a.md
expect_calls 4
expect_status 0
expect_stdout 'audit: none'

# An answer that can't be read gets one more call, as each answer does today, and the second answer counts.
answers "$(at_head 5 "$skip")" none 'The words are a trap.' "$(at_base 5 "$skip")"
audit_run --base base --case case.md a.md
expect_calls 4
expect_status 0
expect_stdout 'audit: none'

# Two answers in turn that can't be read: exit 2, with the cause.
unread() {
  answers "$(at_head 5 "$skip")" none "$1" "$1"
  audit_run --base base --case case.md a.md
  expect_calls 4
  expect_error "$2"
}
unread 'The words are a trap.' "can't read this line of claude's answer"
unread '' 'empty answer'
unread $'2 | 5 | "\xff" | Not UTF-8.' "isn't UTF-8"
unread "$(at_base 4 'Run the check now.')" "quotes words that aren't in the text"

# The extra call fails: exit 2, with the cause.
mkdir -p "$FX/fail3"
cat > "$FX/fail3/claude" <<EOF
#!/usr/bin/env bash
"$B/bin/claude" "\$@"
st=\$?
[ "\$(cat "$B/calls")" != 3 ] || { echo 'usage limit reached' >&2; exit 1; }
exit "\$st"
EOF
chmod +x "$FX/fail3/claude"
path="$PATH"
PATH="$FX/fail3:$path"
answers "$(at_head 5 "$skip")" none "$(at_base 5 "$skip")"
audit_run --base base --case case.md a.md
PATH="$path"
expect_calls 3
expect_error 'usage limit reached'
exit 0
