#!/usr/bin/env bash
# shellcheck disable=SC2034 # expect_status, from the sourced library, reads STATUS.
# #94: Given setup.sh on a new repo, then it creates the label factory:needs-refinement, and not factory:draft.
source "$(dirname "$0")/../lib/factory.sh"
fx_new_repo
fx_setup
expect_status 0
state_is '.labels["factory:needs-refinement"].name == "factory:needs-refinement"'
state_is '.labels["factory:draft"] == null'
exit 0
