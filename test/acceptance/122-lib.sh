# shellcheck shell=bash
# For the #122 tests. Source it after test/lib/factory.sh.
# "The newest lock" is the issue's lock tag on origin with the highest amendment number, or acceptance/<N> when it
# has no amendment. Each test writes the PR's verdicts itself, with fx_verdicts.

# locked_pr [amendments]: a repo with AUTO_MERGE on, and PR 9 for the risk:low issue 5, with no comment. The tests
# are locked as acceptance/5, then amended <amendments> times, as acceptance/5.1 and then acceptance/5.2. Every
# lock is on origin, and the PR's tests are the newest lock's, so the PR lacks only a verdict. Sets HEAD_SHA.
locked_pr() {
  local k=0
  fx_repo main on
  fx_issue_branch 5
  fx_write_test 5 'exit 0'
  fx_commit_here "Add acceptance tests for #5"
  fx_lock_ref tag acceptance/5
  while [ "$k" -lt "${1:-0}" ]; do k=$((k + 1)); fx_amend 5 "$k" "exit 0 # amendment $k"; done
  echo "change for #5" > "$WORK/change-5.txt"
  fx_commit_here "Implement #5"
  fx_pr_open 5 9
  fx_state '.comments["9"] = []'
}

# would_merge: with --dry-run, the gate exits 0 and says that it would merge the PR.
would_merge() {
  fx_gate 9 --dry-run
  expect_status 0
  expect_line "GATE: WOULD MERGE into main"
}

# refused: the gate exits 1 with --dry-run. Run for real, it exits 1 too, and the PR doesn't merge.
refused() {
  fx_gate 9 --dry-run
  expect_status 1
  expect_line "GATE: NOT READY"
  fx_gate 9
  expect_status 1
  expect_line "GATE: NOT READY"
  state_is '.pulls["9"].merged == false'
}
