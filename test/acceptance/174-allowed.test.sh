#!/usr/bin/env bash
# #174: Given this repo's .factory/bans and tracked shell scripts that each hold only one of sed $'s/\r$//' f,
# tr -d '\r', contact, stack, readarray_like or source ./lib.sh, then bans.sh prints nothing for them and exits 0.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/174-lib.sh"
fx_repo_bans
fx_tracked ok-0.sh "$SED \$${Q}s/\\r\$//${Q} f"
fx_tracked ok-1.sh "tr -d ${Q}\\r${Q}"
fx_tracked ok-2.sh "contact"
fx_tracked ok-3.sh "stack"
fx_tracked ok-4.sh "readarray_like"
fx_tracked ok-5.sh "$SRC ./lib.sh"
fx_tracked ok-6.sh "$SED -e \$${Q}s/\\r\$//${Q} f"
fx_rule_run
expect_status 0
expect_lines 0
exit 0
