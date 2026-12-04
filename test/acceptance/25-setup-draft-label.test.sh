#!/usr/bin/env bash
# #25. Since #94, the label is factory:needs-refinement, which replaced factory:draft.
# Given a new repo, when setup.sh runs, then the repo has a label factory:needs-refinement.
source "$(dirname "$0")/../lib/factory.sh"
fx_new_repo
fx_setup
expect_status 0
state_is '.labels["factory:needs-refinement"].name == "factory:needs-refinement"'
