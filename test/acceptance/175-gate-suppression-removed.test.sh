#!/usr/bin/env bash
# #175: Given SUPPRESSIONS='shellcheck disable' on the trunk, and a PR that only removes a line that matches it,
# then the gate gives no reason about a suppression.
# The trunk's a.sh holds "# shellcheck disable=SC2086". One case removes that line, one removes a.sh, and one
# removes the line in a PR into a milestone branch, where the gate would flag the reason. AUTO_MERGE=on.
source "$(dirname "$0")/../lib/factory.sh"
# run_case <how> <base>
run_case() {
  ( source "$(dirname "$0")/../lib/factory.sh"
    source "$(dirname "$0")/175-lib.sh"
    fx_repo main on
    fx_suppressions "'shellcheck disable'"
    fx_on main
    printf 'echo one\n%s\necho two\n' "$SUP_LINE" > "$WORK/a.sh"
    fx_commit main "Add a.sh"
    [ "$2" = main ] || fx_branch "$2"
    fx_pr 5 9 "$2"
    g switch -q "$BRANCH"
    case "$1" in
      line) printf 'echo one\necho two\n' > "$WORK/a.sh" ;;
      file) g rm -q a.sh ;;
    esac
    fx_commit_here "Remove the suppression"
    fx_pr_open 5 9 "$2"
    if [ "$2" = main ]; then
      fx_gate 9 --dry-run
    else
      fx_state '.issues["5"].milestone = {number: 2, title: "Two"}'
      fx_gate 9
    fi
    expect_status 0
    expect_no_suppression
    if [ "$2" = main ]; then
      expect_line "GATE: WOULD MERGE into main"
    else
      expect_line "GATE: MERGED into milestone-2"
      state_is '.issues["5"].labels | map(.name) | index("factory:flagged") == null'
    fi
  ) || { echo "in the case: $*" >&2; exit 1; }
}
run_case line main
run_case file main
run_case line milestone-2
exit 0
