#!/usr/bin/env bash
# #691: given a repo whose SPECS_DIR holds only a.md and whose ADRS_DIR doesn't exist, when `setup.sh <repo>` runs,
# then ADRS_DIR has a .gitkeep, and SPECS_DIR has none.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/104-lib.sh"
setup_new
mkdir -p "$WORK/docs/specs"
echo "# A spec" > "$WORK/docs/specs/a.md"
[ "$(ls -A "$WORK/docs/specs")" = a.md ] || fail "SPECS_DIR doesn't hold only a.md"
[ ! -e "$WORK/docs/adrs" ] || fail "ADRS_DIR exists already"
setup_run
expect_status 0
[ -f "$WORK/docs/adrs/.gitkeep" ] || fail "ADRS_DIR has no .gitkeep"
[ ! -e "$WORK/docs/specs/.gitkeep" ] || fail "SPECS_DIR has a .gitkeep"
exit 0
