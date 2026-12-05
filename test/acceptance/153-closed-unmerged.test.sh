#!/usr/bin/env bash
# #153: Given a PR that was closed without a merge, when the gate runs on it, then the gate refuses with
# "PR isn't open", as now. It changes nothing on GitHub.
source "$(dirname "$0")/153-lib.sh"
fx_milestone_pr 3 8 '[{"name": "risk:high"}, {"name": "factory:review"}]'
fx_state '.pulls["8"].state = "closed" | .pulls["8"].merged = false'
: > "$FAKE_GH_LOG"
fx_gate 8
expect_one_refusal "- PR isn't open"
expect_no_writes
state_is '.issues["3"].state == "open"'
state_is '.issues["3"].labels | map(.name) | index("factory:review")'
