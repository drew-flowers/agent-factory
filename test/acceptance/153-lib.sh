#!/usr/bin/env bash
# Helpers for #153's tests: the gate finishes an issue after the merge.
# shellcheck shell=bash
source "$(dirname "$0")/../lib/factory.sh"

# fx_milestone_pr <issue> <pr> <labels JSON>: a ready PR into milestone-5 for an issue of milestone 5 with these
# labels. The trunk is main, the default branch, with AUTO_MERGE=off.
fx_milestone_pr() {
  fx_repo main off
  fx_branch milestone-5
  fx_pr "$1" "$2" milestone-5
  fx_state --arg n "$1" --argjson l "$3" '.issues[$n].milestone = {number: 5, title: "Five"} | .issues[$n].labels = $l'
}

# fx_merged <pr>: the PR merged on GitHub, by something other than this run of the gate, and its base gained a
# commit since, so the rules for an open PR would refuse it as behind its base.
fx_merged() {
  local base
  base="$(jq -r --arg pr "$1" '.pulls[$pr].base.ref' "$FAKE_GH_STATE")"
  fx_on "$base"
  echo "a newer change on $base" > "$WORK/newer.txt"
  fx_commit "$base" "A newer change on $base"
  fx_state --arg pr "$1" '.pulls[$pr].merged = true | .pulls[$pr].state = "closed"'
}

# flag_comments <pr>: how many of the PR's comments start "factory-flags:".
flag_comments() {
  jq --arg pr "$1" '(.comments[$pr] // []) | map(select(.body | startswith("factory-flags:"))) | length' "$FAKE_GH_STATE"
}

# expect_names <ERE> <ERE>: some line of the output matches both patterns, case ignored.
expect_names() {
  grep -iE -- "$1" "$OUT" | grep -qiE -- "$2" || fail "no output line matches both $1 and $2"
}

# expect_not_merged_line: the output doesn't contain "GATE: MERGED".
expect_not_merged_line() {
  ! grep -qF 'GATE: MERGED' "$OUT" || fail "the output contains GATE: MERGED"
}
