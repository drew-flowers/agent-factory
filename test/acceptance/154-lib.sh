# shellcheck shell=bash
# For the #97, #154 and #58 tests of the clean-up workflow. Source it after test/lib/factory.sh.
# "An issue PR": a PR from a branch issue-<N>-... in this repo, o/r. The issue is 5 and the PR is 9, unless a test
# says otherwise. The event says which branch is the default, in repository.default_branch, as GitHub sends it, and
# origin's default branch is the same. "The script runs": the step of the clean-up workflow that reads
# GITHUB_EVENT_PATH runs, for each copy of the workflow: the template that setup.sh installs, and this repo's
# .github/workflows/factory-cleanup.yml. A test builds each fixture once, saves it with fx_save, and restores it
# before each case (ADR 0042).

# CLEANUP_COPIES: the copies of the workflow to run. This repo's copy is on the list only while it differs from the
# template, because a run of the same file is a duplicate. 58-cleanup-workflow-file.test.sh fails while they differ.
# shellcheck disable=SC2034 # The tests that source this read CLEANUP_COPIES.
CLEANUP_COPIES=("$CLEANUP_WORKFLOW")
cmp -s "$CLEANUP_WORKFLOW" "$ROOT/.github/workflows/factory-cleanup.yml" \
  || CLEANUP_COPIES+=("$ROOT/.github/workflows/factory-cleanup.yml")

# cu_repo [default-branch]: origin with that default branch, main unless given, and a branch milestone-7.
cu_repo() {
  CU_DEFAULT="${1:-main}"
  fx_repo "$CU_DEFAULT" on
  fx_branch milestone-7 "$CU_DEFAULT"
}

# cu_keep <name>: save the fixture as <name>, with the default branch that cu_repo set.
cu_keep() { echo "CU_DEFAULT=$CU_DEFAULT" > "$FX/cu-default"; fx_save "$1"; }

# cu_use <name>: put back the fixture that cu_keep <name> saved, and its default branch.
cu_use() {
  fx_restore "$1"
  # shellcheck disable=SC1091
  . "$FX/cu-default"
}

# cu_fresh: remove every file of the fixture but the saved ones, so that the test can build another in $FX.
cu_fresh() { (cd "$FX" && find . -mindepth 1 -maxdepth 1 ! -name '.snap-*' -exec rm -rf {} +) || fail "fresh"; }

# cu_issue <n> <state> <labels...>: issue <n> on the fake GitHub, in <state>, with exactly those labels.
cu_issue() {
  local n="$1" st="$2" labels; shift 2
  labels="$(jq -cn '$ARGS.positional | map({name: .})' --args "$@")" || fail "can't list the labels"
  fx_issue "$n" "$st"
  fx_state --arg n "$n" --argjson l "$labels" '.issues[$n].labels = $l'
}

# cu_run <workflow> <merged> <head-ref> <base-ref> [head-repo]: write a pull_request closed event for PR 9 from
# <head-ref> into <base-ref>, and run the workflow's script on it, with an empty log of gh calls. <head-repo> is
# o/r unless given; another name means a fork, and "null" means the fork was deleted, as GitHub then sends it.
# The head branch is on origin before the run, at the default branch's commit. Sets STATUS; the output is in $OUT.
cu_run() {
  local wf="$1" merged="$2" head="$3" base="$4" hr="${5:-o/r}"
  git -C "$ORIGIN" update-ref "refs/heads/$head" "refs/heads/$CU_DEFAULT" || fail "setup: branch $head"
  jq -n --argjson m "$merged" --arg h "$head" --arg b "$base" --arg hr "$hr" --arg d "$CU_DEFAULT" '{
    action: "closed",
    number: 9,
    pull_request: {number: 9, merged: $m, state: "closed",
                   head: {ref: $h, repo: (if $hr == "null" then null else {full_name: $hr} end)},
                   base: {ref: $b, repo: {full_name: "o/r"}}},
    repository: {full_name: "o/r", default_branch: $d}
  }' > "$FX/event.json" || fail "can't write the event"
  : > "$FAKE_GH_LOG"
  fx_lock_workflow "$wf"
}

# cu_changes <regex>: print the gh calls in the log that aren't a GET, to a path that matches <regex>.
cu_changes() {
  jq -c --arg re "$1" 'select(.method != "GET") | select(.path | test($re))' "$FAKE_GH_LOG"
}
