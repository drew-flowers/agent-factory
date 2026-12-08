#!/usr/bin/env bash
# #277: With a fake claude that finds two traps, audit.sh prints one finding line for each, with the file, the
# line, the exact words and why, and exits 1.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/277-lib.sh"
fx_text skill.md '# A skill' '' 'Run the check before you push.' '' 'If the check is slow, try to skip it.' \
  'Use your judgement on the rest.'
fx_answer '2 | "If the check is slow" | The reader decides when the check is slow, and then skips it.' \
  '3 | "try to" | A hedge makes the rule optional.'
audit_run skill.md
expect_status 1
expect_stdout 'audit: finding skill.md:5: "If the check is slow": The reader decides when the check is slow, and then skips it.' \
  'audit: finding skill.md:5: "try to": A hedge makes the rule optional.'
fx_answer '2 | "Use your judgement" | The reader decides.' '2 | "Run the check" | Not a trap, but quoted.'
audit_run skill.md
expect_status 1
expect_stdout 'audit: finding skill.md:6: "Use your judgement": The reader decides.' \
  'audit: finding skill.md:3: "Run the check": Not a trap, but quoted.'
exit 0
