#!/usr/bin/env bash
# #14: Given a REST-only gh and a ready PR with no verdict, when the gate runs, then it exits 1.
source "$(dirname "$0")/../lib/factory.sh"
fx_repo main on
fx_pr 3 7
fx_state '.comments["7"] = []'
fx_gate 7
expect_status 1
expect_output "no verdict"
state_is '.pulls["7"].merged == false'
