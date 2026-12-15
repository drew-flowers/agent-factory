#!/usr/bin/env bash
# #429: Given a PR into the trunk with AUTO_MERGE=on, a risk:low issue that has locked tests, a pass verdict, and a
# body with a "factory-choice:" line: the gate merges the PR, and doesn't print "GATE: NEEDS OWNER". The line sends
# nothing to the owner, so the issue gets no factory:needs-human.
source "$(dirname "$0")/429-lib.sh"
ch_fixture

ch_pr main "$(ch_body $'Closes #5\n\nfactory-choice: step 4: took option B: best on the three tests\n')"
fx_gate 9
expect_status 0
expect_line "GATE: MERGED into main"
state_is '.pulls["9"].merged == true'
! grep -qF "GATE: NEEDS OWNER" "$OUT" || fail "the gate sent the PR into the trunk to the owner"
state_is '.issues["5"].labels | map(.name) | index("factory:needs-human") | not'
exit 0
