#!/usr/bin/env bash
# #126: Given a first lock acceptance/<N> at a blob, when the gate runs on the PR, then it refuses.
# The PR's first commit adds the tests and the next adds the code, as a locked PR's would. The tag is plain or
# annotated, at the PR's test or at another file. The gate runs from a clone at the base, and from a clone with
# the PR's branch checked out.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/126-lib.sh"

for kind in plain annotated; do
  for text in 'exit 0' 'not a test'; do
    for where in base branch; do
      ( source "$(dirname "$0")/../lib/factory.sh"
        source "$(dirname "$0")/126-lib.sh"
        fx_repo main on
        fx_issue_branch 5
        fx_write_test 5 'exit 0'
        fx_commit_here "Add acceptance tests for #5"
        echo "change for #5" > "$WORK/change-5.txt"
        fx_commit_here "Implement #5"
        tag_on_origin "$kind" acceptance/5 "$(origin_blob "$text")"
        fx_pr_open 5 9
        [ "$where" = base ] || g switch -q "$BRANCH"
        fx_gate 9 --dry-run
        expect_status 1
        expect_line "GATE: NOT READY"
        refuses_for_real
      ) || { echo "case: a $kind tag acceptance/5 at a blob of '$text', clone at the $where" >&2; exit 1; }
    done
  done
done
exit 0
