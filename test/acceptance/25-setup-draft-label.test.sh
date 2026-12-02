#!/usr/bin/env bash
# #25: Given a new repo, when setup.sh runs, then the repo has a label factory:draft.
source "$(dirname "$0")/../lib/factory.sh"
fx_new_repo
fx_setup
expect_status 0
state_is '.labels["factory:draft"].name == "factory:draft"'
