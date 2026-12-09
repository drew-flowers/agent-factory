#!/usr/bin/env bash
# #30: Given a PR into a milestone branch, and one of the rules that send a PR to the owner applies, other than
# "AUTO_MERGE is off", when the gate runs, then it merges the PR. It lists the rule under
# "flags for the milestone review:", and it gives no other flag.
# One case for each rule. The trunk has AUTO_MERGE=off. For the size rule, the count belongs to #214's tests.
source "$(dirname "$0")/../lib/factory.sh"
run_case() { # <name> <flag line>, with the setup in the case statement below
  ( source "$(dirname "$0")/../lib/factory.sh"
    fx_repo main off
    fx_branch milestone-2
    fx_pr 5 9 milestone-2
    labels='[{"name": "risk:low"}, {"name": "factory:review"}]'
    case "$1" in
      not-risk-low) labels='[{"name": "factory:review"}]' ;;
      risk-high) labels='[{"name": "risk:low"}, {"name": "risk:high"}, {"name": "factory:review"}]' ;;
      protected) fx_pr_change 5 9 CLAUDE.md "Notes for Claude." ;;
      lines) fx_pr_change 5 9 big.txt "$(fx_lines 450)" ;;
    esac
    # fx_pr_change reopens the PR into main, so point it back at the milestone branch.
    fx_state --argjson l "$labels" '.issues["5"].milestone = {number: 2, title: "Two"} | .issues["5"].labels = $l
                                    | .pulls["9"].base.ref = "milestone-2"'
    fx_gate 9
    expect_status 0
    expect_line "GATE: MERGED into milestone-2"
    state_is '.pulls["9"].merged == true'
    flags="$(sed -n '/^flags for the milestone review:$/,/^GATE:/p' "$OUT" | grep -E '^- ' | sed 's/[[:space:]]*$//')"
    if [ "$1" = lines ]; then
      [[ "$flags" =~ ^-\ [0-9]+\ changed\ lines\ is\ over\ the\ 400\ limit$ ]] || fail "case lines: expected one size flag, got: $flags"
    else
      [ "$flags" = "$2" ] || fail "case $1: expected the one flag \"$2\", got: $flags"
    fi
  ) || fail "case $1"
}
run_case not-risk-low "- issue #5 isn't risk:low"
run_case risk-high "- issue #5 is risk:high"
run_case protected "- touches protected paths: CLAUDE.md"
run_case lines "- <N> changed lines is over the 400 limit"
