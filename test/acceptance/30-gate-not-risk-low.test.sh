#!/usr/bin/env bash
# #30: Given an otherwise ready PR into the trunk whose issue has no risk label, when the gate runs, then it
# exits 2 and gives one reason: "- issue #5 isn't risk:low".
source "$(dirname "$0")/../lib/factory.sh"
fx_repo main on
fx_pr 5 9
fx_state '.issues["5"].labels = [{name: "factory:review"}]'
fx_gate 9 --dry-run
expect_one_owner_reason "- issue #5 isn't risk:low"
