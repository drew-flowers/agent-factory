#!/usr/bin/env bash
# #126: Given an amendment tag acceptance/<N>.1 on origin at a tree, when the gate runs on the PR, then it refuses.
# Its output names acceptance/<N>.1 and says that it isn't a commit.
# The tree is the PR head's whole tree, or its test folder. The tag is plain or annotated. The gate runs from a
# clone at the base, and from a clone with the PR's branch checked out.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/126-lib.sh"

for kind in plain annotated; do
  for tree in '' test/acceptance; do
    for where in base branch; do
      ( source "$(dirname "$0")/../lib/factory.sh"
        source "$(dirname "$0")/126-lib.sh"
        pr_with_first_lock 'exit 0 # changed to fit the code'
        g push -q -u origin "$BRANCH"
        tag_on_origin "$kind" acceptance/5.1 "$(git -C "$WORK" rev-parse "HEAD:$tree")"
        fx_pr_open 5 9
        [ "$where" = base ] || g switch -q "$BRANCH"
        fx_gate 9 --dry-run
        expect_status 1
        expect_line "GATE: NOT READY"
        expect_not_a_commit acceptance/5.1
        refuses_for_real
      ) || { echo "case: a $kind tag acceptance/5.1 at the tree '$tree', clone at the $where" >&2; exit 1; }
    done
  done
done
exit 0
