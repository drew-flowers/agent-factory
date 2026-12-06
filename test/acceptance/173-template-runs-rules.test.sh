#!/usr/bin/env bash
# shellcheck disable=SC2034 # expect_status, from the sourced library, reads STATUS.
# #173: Given the check template from skills/shape/templates/check.sh and a rule that prints a finding, when the
# template runs, then its output has the finding with the rule's name before it.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/173-lib.sh"
fx_rule a.sh "echo 'x.sh:1: bad: do y'; exit 1"
run_check "$TEMPLATE"
expect_line "a.sh: x.sh:1: bad: do y"
exit 0
