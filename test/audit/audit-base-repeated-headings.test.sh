#!/usr/bin/env bash
# audit.sh --base --case: when a heading line comes more than once in a file, the base section of the n-th section
# with that heading is the n-th section with that heading at the base.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/../acceptance/277-lib.sh"
source "$(dirname "$0")/../acceptance/458-lib.sh"

repo_init
fx_text r.md '## Example' 'First example.' '## Example' 'Second example.' '## Example' 'Third example.'
fx_text case.md '## State' '' 'The check is slow.' '' '## Criterion' '' 'A reader runs the check.'
commit base
cg branch base
fx_text r.md '## Example' 'First example.' '## Example' 'Second example, changed.' '## Example' 'Third example.'
commit head

answers none none
audit_run --base base --case case.md r.md
expect_status 0
expect_calls 2
expect_message 1 HEAD 'r.md sent 3-4 named 4'
expect_message 2 base 'r.md sent 3-4 named -'
exit 0
