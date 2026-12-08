#!/usr/bin/env bash
# #287: A finding that quotes "Escalate when stuck" matches the line "**Escalate** when stuck": audit.sh prints the
# finding with that line's number and the words as the model quoted them, and exits 1.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/277-lib.sh"
fx_text skill.md '# A skill' '' '**Escalate** when stuck.' 'Run the check.'
fx_answer '2 | "Escalate when stuck" | The reader decides when it is stuck.'
audit_run skill.md
expect_status 1
expect_stdout 'audit: finding skill.md:3: "Escalate when stuck": The reader decides when it is stuck.'
exit 0
