#!/usr/bin/env bash
# #15: Given the develop repo, when the gate runs without --dry-run on a ready PR into develop,
# then the gate merges the PR and closes issue #N.
source "$(dirname "$0")/../lib/factory.sh"
fx_develop_repo
fx_pr 3 7 develop
fx_gate 7
expect_status 0
state_is '.pulls["7"].merged == true'
state_is '.issues["3"].state == "closed"'
