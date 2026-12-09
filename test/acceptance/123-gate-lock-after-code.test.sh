#!/usr/bin/env bash
# #123: Given a PR whose tag `acceptance/<N>` is on origin at a commit that comes after a code commit, when the
# gate runs, then it exits 1 with a line that says the tests weren't locked before the code.
# Someone made the tag by hand, as a plain tag or an annotated one. Nothing else is wrong with the PR, so the
# line is the gate's one reason, and the gate doesn't merge the PR. Also: a first lock on top of the base whose
# one commit holds the code with the tests, which isn't on the base either.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/123-lib.sh"
run_case() { # <name>
  ( source "$(dirname "$0")/../lib/factory.sh"
    fx_repo main on
    fx_issue_branch 5
    case "$1" in
      after-code-plain | after-code-annotated) code_commit a ;;
      with-code) echo "code: a" > "$WORK/a.txt" ;;
    esac
    tests_commit
    if [ "$1" = after-code-annotated ]; then
      fx_lock_ref tag acceptance/5
    else
      g push -q origin HEAD:refs/tags/acceptance/5
    fi
    code_commit b
    fx_pr_open 5 9
    fx_gate 9 --dry-run
    expect_not_before_code
    fx_gate 9
    expect_not_before_code
    state_is '.pulls["9"].merged == false'
  ) || { echo "case: $1" >&2; exit 1; }
}
for c in after-code-plain after-code-annotated with-code; do run_case "$c"; done
exit 0
