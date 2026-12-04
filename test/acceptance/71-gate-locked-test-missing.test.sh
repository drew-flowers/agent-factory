#!/usr/bin/env bash
# #71: Given a check that exits 0 and writes no line for a locked test, then the gate refuses with the line
# "- locked test didn't run: <path>".
# The locked test is test/acceptance/5.test.sh. The results hold lines for other files only, including one whose
# path ends with the locked test's path, one that names it with ./ in front, and one that names it in other case.
source "$(dirname "$0")/../lib/factory.sh"
t=test/acceptance/5.test.sh
fx_repo main on
fx_check_script main "printf '%s\n' 'pass test/acceptance/other.test.sh' 'pass x/$t' 'pass ./$t' 'pass TEST/acceptance/5.test.sh' > \"\$FACTORY_RESULTS\"; exit 0"
fx_pr 5 9
fx_gate 9
expect_status 1
expect_line "GATE: NOT READY"
expect_line "- locked test didn't run: $t"
state_is '.pulls["9"].merged == false'
exit 0
