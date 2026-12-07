#!/usr/bin/env bash
# #241: Given PROTECTED='^(\.factory/' on the trunk, AUTO_MERGE=on, and a passing risk:low PR into the trunk that
# adds .factory/rules/x.sh, when the gate runs, then it doesn't merge, and a reason names PROTECTED.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/241-lib.sh"
unreadable_case PROTECTED main
fx_gate 9
expect_not_merged_naming PROTECTED
