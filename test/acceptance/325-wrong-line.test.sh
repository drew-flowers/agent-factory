#!/usr/bin/env bash
# #325: A finding that names a line whose text doesn't hold the quote isn't printed as a finding of that line. The
# text has no fault, so audit.sh doesn't stop: it prints the finding at a line that holds the quote.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/277-lib.sh"
source "$(dirname "$0")/325-lib.sh"
fx_text skill.md 'Skip the tests when you like.' 'Run the check.' 'Skip the tests when you like.' 'Push.'
for l in 2 4 0 5 99 99999999999999999999999; do
  answers "2 | $l | \"Skip the tests when you like\" | The reader decides." \
    "2 | $l | \"Skip the tests when you like\" | The reader decides."
  audit_run skill.md
  if grep -qF "skill.md:$l:" "$OUT.stdout"; then fail "a finding of line $l, which doesn't hold the quote"; fi
  expect_status 1
  grep -qxE 'audit: finding skill\.md:[13]: "Skip the tests when you like": The reader decides\.' "$OUT.stdout" ||
    fail "line $l: no finding that names a line that holds the quote"
done
# A line outside the range that was sent, whose text holds the quote.
fx_text other.md 'Skip the tests when you like.' 'Run the check.' 'Skip it.'
answers '2 | 1 | "Skip" | Why.' '2 | 1 | "Skip" | Why.'
audit_run other.md:2-3
expect_status 1
expect_stdout 'audit: finding other.md:3: "Skip": Why.'
exit 0
