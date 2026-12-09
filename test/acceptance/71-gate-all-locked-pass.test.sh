#!/usr/bin/env bash
# #71: Given a check that writes "pass <path>" for every locked test, and lines for other files in any form, then
# the gate passes this rule.
# Every locked test: the first lock's test/acceptance/5.test.sh, and test/acceptance/5b.test.sh from an amendment.
# Other lines: a fail line for a file that isn't locked, a blank line, a line with no path, other words, a CRLF
# line ending, and bytes that aren't UTF-8. "Passes this rule": the PR is otherwise ready, so the gate merges it.
source "$(dirname "$0")/../lib/factory.sh"
fx_repo main on
fx_check_script main "printf 'fail test/acceptance/other.test.sh\n\npass\nPASSED test/acceptance/5.test.sh\npass test/acceptance/5.test.sh\r\nok \377\376\npass test/acceptance/5.test.sh\npass test/acceptance/5b.test.sh\n' > \"\$FACTORY_RESULTS\"; exit 0"
fx_pr 5 9
g switch -q "$BRANCH"
printf '#!/usr/bin/env bash\nexit 0\n' > "$WORK/test/acceptance/5b.test.sh"
fx_commit_here "Amend acceptance tests for #5"
g tag -a acceptance/5.1 -m acceptance/5.1; g push -q origin refs/tags/acceptance/5.1
fx_pr_open 5 9 main
fx_gate 9
expect_status 0
expect_line "GATE: MERGED into main"
state_is '.pulls["9"].merged == true'
exit 0
