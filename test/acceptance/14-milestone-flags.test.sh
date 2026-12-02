#!/usr/bin/env bash
# #14: Given a REST-only gh, when the gate merges a PR with flags into a milestone branch, then it adds
# factory:flagged, posts the factory-flags: comment, and closes the issue.
source "$(dirname "$0")/../lib/factory.sh"
fx_repo main off
fx_branch milestone-5
fx_pr 3 8 milestone-5
fx_state '.issues["3"].milestone = {number: 5, title: "Five"} | .issues["3"].labels = [{name: "risk:high"}, {name: "factory:review"}]'
fx_gate 8
expect_status 0
state_is '.pulls["8"].merged == true'
state_is '.issues["3"].labels | map(.name) | index("factory:flagged")'
state_is '.comments["8"] | map(select(.body | startswith("factory-flags:"))) | length == 1'
state_is '.issues["3"].state == "closed"'
