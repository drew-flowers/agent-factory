#!/usr/bin/env bash
# #469: the gate removes no CR from the PR's comments before it looks for its own factory-flags: comment. Given a
# PR into a milestone that is already merged, with a flag to post, whose only comment that names factory-flags:
# has a CR before that name, the gate posts its factory-flags: comment. That comment doesn't start with
# "factory-flags:", so it isn't one.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/30-lib.sh"
gc_repo off
gc_lock start
gc_save

gc_pr start start-lock start-impl milestone-2
gc_labels risk:low factory:review
fx_state '.pulls["9"].body = "Closes #5\nfactory-choice: a"
          | .pulls["9"].merged = true | .pulls["9"].state = "closed"
          | .comments["9"] += [{id: 2, body: "\rfactory-flags: old"}]'
fx_gate 9
expect_status 0
expect_line "GATE: ALREADY MERGED"
state_is '.comments["9"] | map(select(.body | startswith("factory-flags:")) | .body) == ["factory-flags: factory-choice: a; "]'
exit 0
