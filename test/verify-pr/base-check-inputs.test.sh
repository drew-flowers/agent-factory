#!/usr/bin/env bash
# base-check.sh's handling of its caller's values: an issue number with leading zeros names the same issue, and a
# relative FACTORY_RESULTS in the caller's shell writes no file into the checkout.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/../acceptance/326-lib.sh"
source "$(dirname "$0")/../acceptance/662-lib.sh"

usual_pr
export FACTORY_RESULTS=results.txt
base_check main 005
unset FACTORY_RESULTS
expect_status 1
expect_ran test/acceptance/5.test.sh
[ -z "$(git -C "$WORK" status --porcelain --untracked-files=all)" ] || fail "the run wrote into the checkout"
exit 0
