#!/usr/bin/env bash
# #664: issue.sh move <N> <M> puts issue N in milestone M and changes nothing else of it. A number that isn't a whole
# number from 1 to 999999999, or another count of arguments, exits 1 with no call to GitHub. A refused change exits 2
# and names the call.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/218-lib.sh"
repo_218
add_issue 12 open "Bug twelve" factory:ready risk:low type:bug
fx_state '.milestones["4"] = {number: 4, title: "Bugs", description: "", state: "open"}'

# rest: print the parts of issue 12 that a move leaves as they are.
rest() { jq -cS '.issues["12"] | del(.milestone)' "$FAKE_GH_STATE"; }
milestone() { jq -r '.issues["12"].milestone.number // "none"' "$FAKE_GH_STATE"; }
before="$(rest)"
expect "milestone of the scene" "$(milestone)" none

FAKE_GH_FAIL='^PATCH .*/issues/12$' in_clone /dev/null bash "$ISSUE" move 12 4
expect_status 2
grep -qxF 'issue.sh: GitHub call failed: PATCH repos/{owner}/{repo}/issues/12' "$FX/stderr" \
  || fail "the refused call isn't named: $(cat "$FX/stderr")"
expect "milestone after a refusal" "$(milestone)" none

in_clone /dev/null bash "$ISSUE" move 12 4
expect_status 0
expect "milestone" "$(milestone)" 4
expect "title, body, labels and state" "$(rest)" "$before"

: > "$FAKE_GH_LOG"
for bad in "" 0 -1 +1 01 1.5 abc '12 ' 12345678901234567890 1000000000 $'\xff'; do
  in_clone /dev/null bash "$ISSUE" move "$bad" 4
  expect_status 1
  in_clone /dev/null bash "$ISSUE" move 12 "$bad"
  expect_status 1
done
no_calls

# usage_of_move: fail unless the last run exited 1 and printed the usage of move.
usage_of_move() {
  expect_status 1
  grep -qF 'issue.sh move <issue number> <milestone number>' "$FX/stderr" \
    || fail "no usage of move: $(cat "$FX/stderr")"
}
in_clone /dev/null bash "$ISSUE" move 12
usage_of_move
in_clone /dev/null bash "$ISSUE" move 12 4 5
usage_of_move
no_calls
exit 0
