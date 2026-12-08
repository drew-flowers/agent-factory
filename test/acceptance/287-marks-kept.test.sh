#!/usr/bin/env bash
# #287: A quote that keeps the Markdown marks matches as it did before.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/277-lib.sh"
fx_text skill.md 'Run the check.' '**Escalate** when stuck.' 'The verdict is `human`, never `pass`.'
fx_answer '2 | "**Escalate** when stuck" | Why.' '2 | "`human`, never `pass`" | Why.'
audit_run skill.md
expect_status 1
expect_stdout 'audit: finding skill.md:2: "**Escalate** when stuck": Why.' \
  'audit: finding skill.md:3: "`human`, never `pass`": Why.'
exit 0
