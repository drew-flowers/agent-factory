#!/usr/bin/env bash
# An amendment can delete a locked test. The check can't run a test that the newest lock doesn't have, so the gate
# doesn't ask for its result. The deleted test stays locked: a PR that brings it back changes a locked test.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/../acceptance/29-lib.sh"
fx_repo main on
keep repo

# deleting_pr <pr>: issue 5's branch locks two tests, then amendment acceptance/5.1 deletes one of them.
deleting_pr() {
  fx_issue_branch 5
  fx_write_test 5 'exit 0'
  printf '#!/usr/bin/env bash\nexit 0\n' > "$WORK/test/acceptance/5-probe.test.sh"
  fx_commit_here "Add acceptance tests for #5"
  fx_lock_ref tag acceptance/5
  g rm -q test/acceptance/5-probe.test.sh
  fx_commit_here "Amend acceptance tests for #5"
  fx_lock_ref tag acceptance/5.1
  echo "change for #5" > "$WORK/change-5.txt"
  fx_commit_here "Implement #5"
}

( use repo
  deleting_pr
  fx_pr_open 5 9 main
  fx_gate 9
  expect_status 0
  state_is '.pulls["9"].merged == true'
) || { echo "with a locked test that the amendment deletes" >&2; exit 1; }

( use repo
  deleting_pr
  printf '#!/usr/bin/env bash\nexit 0\n' > "$WORK/test/acceptance/5-probe.test.sh"
  fx_commit_here "Bring back the probe"
  fx_pr_open 5 9 main
  fx_gate 9
  expect_one_refusal "- locked test changed: test/acceptance/5-probe.test.sh"
) || { echo "with the deleted test brought back after the amendment" >&2; exit 1; }
exit 0
