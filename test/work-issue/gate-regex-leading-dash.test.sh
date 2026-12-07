#!/usr/bin/env bash
# The gate's regex settings (#241), past its acceptance tests. A PROTECTED or IGNORE_SIZE regex that starts with "-"
# is a regex, not an option of grep: its rule still sends the PR to the owner.
source "$(dirname "$0")/../lib/factory.sh"
# run_case <setting> <value> <path> <reason>: with <setting>=<value> on main and AUTO_MERGE=on, a passing risk:low
# PR into the trunk that adds 30 lines to <path> doesn't merge, and a reason contains <reason>.
run_case() {
  ( source "$(dirname "$0")/../lib/factory.sh"
    fx_repo main on
    fx_set main MAX_LINES 10
    fx_set main "$1" "'$2'"
    fx_pr 5 9
    fx_pr_change 5 9 "$3" "$(seq 1 30 | sed 's/^/echo /')"
    fx_gate 9 --dry-run
    expect_status 2
    grep -E '^- ' "$OUT" | grep -qF -- "$4" || fail "no reason contains: $4"
  ) || { echo "with $1='$2'" >&2; exit 1; }
}
run_case PROTECTED '-\.env$|^\.factory/' .factory/rules/x.sh "touches protected paths: .factory/rules/x.sh"
run_case IGNORE_SIZE '-lock\.json$' src/big.sh "changed lines is over the 10 limit"
