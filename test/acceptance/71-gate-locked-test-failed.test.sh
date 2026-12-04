#!/usr/bin/env bash
# #71: Given a check that exits 0 and writes "fail <path>" for a locked test, then the gate refuses with the line
# "- locked test didn't pass: <path>". The same holds when a "pass <path>" line for that test is in the file too.
# The locked test is test/acceptance/5.test.sh. The pass line comes before the fail line, and after it.
source "$(dirname "$0")/../lib/factory.sh"
t=test/acceptance/5.test.sh
for lines in "fail $t" "pass $t\nfail $t" "fail $t\npass $t"; do
  ( source "$(dirname "$0")/../lib/factory.sh"
    fx_repo main on
    fx_check_script main "printf '$lines\n' > \"\$FACTORY_RESULTS\"; exit 0"
    fx_pr 5 9
    fx_gate 9
    expect_status 1
    expect_line "GATE: NOT READY"
    expect_line "- locked test didn't pass: $t"
    state_is '.pulls["9"].merged == false'
  ) || { echo "with the results: $lines" >&2; exit 1; }
done
exit 0
