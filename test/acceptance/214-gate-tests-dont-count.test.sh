#!/usr/bin/env bash
# #214: Given MAX_LINES=400, and a PR into the trunk with 300 changed lines in ACCEPTANCE_DIR and 150 changed
# lines elsewhere, when the gate runs, then it doesn't send the PR to the owner for its size.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/214-lib.sh"
fx_repo main on
grep -qx 'MAX_LINES=400' "$WORK/.factory/config" || fail "the config doesn't set MAX_LINES=400"
grep -qx 'ACCEPTANCE_DIR=test/acceptance' "$WORK/.factory/config" || fail "the config doesn't set ACCEPTANCE_DIR=test/acceptance"
sized_pr main test/acceptance 300 code.txt 150
fx_gate 9 --dry-run
expect_would_merge
