#!/usr/bin/env bash
# The gate's calls after the merge (#153): when two of them fail, it names both, makes the others, and names the
# next step. On a merged PR, --dry-run writes nothing to GitHub.
source "$(dirname "$0")/../lib/factory.sh"
setup() {
  fx_repo main off
  fx_branch milestone-5
  fx_pr 3 8 milestone-5
  fx_state '.issues["3"].milestone = {number: 5, title: "Five"}
            | .issues["3"].labels = [{name: "risk:high"}, {name: "factory:review"}]'
}

( source "$(dirname "$0")/../lib/factory.sh"
  setup
  export FAKE_GH_FAIL='^(PATCH .*/issues/3|POST .*/issues/3/labels)$'
  fx_gate 8
  expect_status 1
  expect_line "- add factory:flagged to issue #3"
  expect_line "- close issue #3"
  expect_output "Run the gate on PR 8 again"
  state_is '.issues["3"].labels | map(.name) | index("factory:review") | not'
  state_is '.comments["8"] | map(select(.body | startswith("factory-flags:"))) | length == 1'
  # The next run makes the calls that are left.
  unset FAKE_GH_FAIL
  fx_gate 8
  expect_status 0
  expect_line "GATE: ALREADY MERGED"
  state_is '.issues["3"].state == "closed"'
  state_is '.issues["3"].labels | map(.name) | index("factory:flagged")'
  state_is '.comments["8"] | map(select(.body | startswith("factory-flags:"))) | length == 1'
) || fail "two calls fail"

( source "$(dirname "$0")/../lib/factory.sh"
  setup
  fx_state '.pulls["8"].merged = true | .pulls["8"].state = "closed"'
  : > "$FAKE_GH_LOG"
  fx_gate 8 --dry-run
  expect_status 0
  expect_line "GATE: ALREADY MERGED"
  expect_no_writes
) || fail "dry run on a merged PR"
