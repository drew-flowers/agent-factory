#!/usr/bin/env bash
# #596: setup.sh creates the label factory:refactor.
source "$(dirname "$0")/../lib/factory.sh"
fx_new_repo
fx_setup
expect_status 0
state_is '.labels["factory:refactor"].name == "factory:refactor"'
exit 0
