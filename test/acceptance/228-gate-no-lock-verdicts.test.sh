#!/usr/bin/env bash
# #228: Given the PR for an issue with no lock, into a milestone branch, with a verdict "human <head> none", then
# the gate merges it and also flags "verifier says this needs a person". Given "fail <head> none", then it refuses
# with "verifier said: fail".
# The fail verdict is the one reason, into the milestone branch and into the trunk with AUTO_MERGE on.
source "$(dirname "$0")/../lib/factory.sh"
( source "$(dirname "$0")/../lib/factory.sh"
  source "$(dirname "$0")/228-lib.sh"
  nolock_repo off
  nolock_branch milestone-2
  nolock_open milestone-2 human
  fx_gate 9
  expect_flags "- issue #5 has no locked tests" "- verifier says this needs a person"
) || { echo "in the case: a human verdict" >&2; exit 1; }
for base in milestone-2 main; do
  ( source "$(dirname "$0")/../lib/factory.sh"
    source "$(dirname "$0")/228-lib.sh"
    nolock_repo on
    nolock_branch "$base"
    nolock_open "$base" fail
    fx_gate 9 --dry-run
    expect_one_refusal "- verifier said: fail"
    fx_gate 9
    expect_one_refusal "- verifier said: fail"
    state_is '.pulls["9"].merged == false'
  ) || { echo "in the case: a fail verdict, into $base" >&2; exit 1; }
done
exit 0
