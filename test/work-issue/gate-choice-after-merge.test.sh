#!/usr/bin/env bash
# The gate's factory-choice: flags (#429), past its acceptance tests: run on a PR into a milestone that is already
# merged, the gate gives the flags of the PR body's factory-choice: lines after the flags of the rules, and posts
# them all in the factory-flags: comment that is left to post.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/../acceptance/30-lib.sh"
gc_repo off
gc_lock start
gc_save

gc_pr start start-lock start-impl milestone-2
gc_labels risk:high factory:review
fx_state '.issues["5"].body = "## Risk\n- R\n"
          | .pulls["9"].body = "Closes #5\r\nfactory-choice: a; b\r\n"
          | .pulls["9"].merged = true | .pulls["9"].state = "closed"'
fx_gate 9
expect_status 0
expect_line "GATE: ALREADY MERGED"
flags="$(sed -n '/^flags for the milestone review:$/,/^GATE:/p' "$OUT" | grep -E '^- ')"
[ "$flags" = $'- issue #5 is risk:high: R\n- factory-choice: a, b' ] || fail "expected the two flags, got: $flags"
state_is '.comments["9"] | map(select(.body | startswith("factory-flags:")) | .body)
          == ["factory-flags: issue #5 is risk:high: R; factory-choice: a, b; "]'
exit 0
