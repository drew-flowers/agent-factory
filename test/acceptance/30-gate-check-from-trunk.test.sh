#!/usr/bin/env bash
# #30: Given a trunk whose check fails, and a PR that changes .factory/check.sh to pass, when the gate runs,
# then it exits 1 with "- check failed on a clean checkout".
source "$(dirname "$0")/../lib/factory.sh"
fx_repo main on
fx_check main fail
fx_pr 5 9
fx_pr_change 5 9 .factory/check.sh $'#!/usr/bin/env bash\nexit 0'
fx_gate 9 --dry-run
expect_one_refusal "- check failed on a clean checkout"
