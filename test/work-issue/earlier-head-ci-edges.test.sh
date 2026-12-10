#!/usr/bin/env bash
# #324, the edges of "an earlier head of the PR had CI", for the gate and ci-wait.sh, with the fake gh's workflow runs:
# - a workflow run on the head itself isn't an earlier head: the gate merges, and ci-wait.sh says that no CI ran;
# - an earlier head among many runs of the branch, past the first page, still counts;
# - when GitHub can't list the workflow runs, the gate refuses and ci-wait.sh exits 1, rather than pass.
source "$(dirname "$0")/../lib/factory.sh"
CIWAIT="$ROOT/skills/work-issue/tools/ci-wait.sh"

# setup: a repo with an active workflow and a ready PR 9 whose head has no check runs.
# Run it in a subshell: each case gets a folder of its own.
setup() {
  source "$ROOT/test/lib/factory.sh"
  fx_repo main on
  fx_pr 5 9
  fx_state '.workflows = [{id: 1, name: "check", path: "ci.yml", state: "active"}] | .workflow_runs = []'
}
# wf_runs <sha> <count>: add <count> workflow runs on <sha> on the PR's branch.
wf_runs() {
  fx_state --arg sha "$1" --arg br "$BRANCH" --argjson k "$2" \
    '.workflow_runs += [range($k) as $i | {id: ((.workflow_runs | length) + $i + 1), name: "check", head_sha: $sha,
       head_branch: $br, event: "pull_request", status: "completed", conclusion: "success"}]'
}
ciwait() {
  STATUS=0
  (cd "$WORK" && FACTORY_CI_POLL=1 FACTORY_CI_WAIT=60 FACTORY_CI_START=1 bash "$CIWAIT" 9) > "$OUT" 2>&1 || STATUS=$?
}

( setup
  wf_runs "$HEAD_SHA" 2
  ciwait; expect_status 0; expect_output "no CI ran"
  fx_gate 9; expect_status 0; expect_line "GATE: MERGED into main"
) || exit 1

( setup
  wf_runs "$(git -C "$ORIGIN" rev-parse "$HEAD_SHA^")" 1
  wf_runs "$HEAD_SHA" 150
  ciwait; expect_status 1; expect_output "CI didn't start"
  fx_gate 9; expect_status 1; expect_output "no CI ran on the head"
) || exit 1

( setup
  export FAKE_GH_FAIL='actions/runs'
  ciwait; expect_status 1
  ! grep -q "CI passed" "$OUT" || fail "ci-wait.sh passed without the workflow runs"
  fx_gate 9; expect_status 1; expect_output "can't read the workflow runs"
  state_is '.pulls["9"].merged == false'
) || exit 1
exit 0
