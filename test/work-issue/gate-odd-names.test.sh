#!/usr/bin/env bash
# The gate flags a doc or a protected path whose name has a quote, a backslash or a tab in it, though git quotes
# such names (#92's verifier finding).
source "$(dirname "$0")/../lib/factory.sh"
tab="$(printf '\t')"
# run_case <path> <expected text>
run_case() {
  ( source "$(dirname "$0")/../lib/factory.sh"
    fx_repo main on
    fx_pr 5 9
    fx_pr_change 5 9 "$1" "Some text."
    fx_gate 9 --dry-run
    grep -F "$2" "$OUT" | grep -qF "$1" || fail "no line has '$2' and $1"
  ) || { echo "with the path: $1" >&2; exit 1; }
}
run_case 'docs/specs/a"b.md' "touches the docs:"
run_case 'docs/specs/back\slash.md' "touches the docs:"
run_case "docs/adrs/0001-a${tab}b.md" "touches the docs:"
run_case '.claude/a"b.json' "touches protected paths:"
exit 0
