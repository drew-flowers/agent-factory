#!/usr/bin/env bash
# #218: Given an open queue issue, when queue.sh update <N> runs with a body on standard input, then the issue has
# exactly that body, and when queue.sh close <N> runs, then the issue is closed as completed. An issue that isn't an
# open queue issue, such as a closed one or one without the label, is left as it is, and the script
# exits 1. So does a number that is not a whole number above 0, with no call to GitHub.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/218-lib.sh"
source "$(dirname "$0")/219-lib.sh"
repo_218
add_issue 1 open "Queue" factory:needs-refinement
add_issue 2 open "Ready" factory:ready
add_issue 3 closed "Closed queue" factory:needs-refinement
add_issue 4 open "Queue two" factory:needs-refinement factory:other

in_clone "$(body_of $'The design.\nNo source line.')" bash "$QUEUE" update 1
expect_status 0
printf 'The design.\nNo source line.' > "$FX/want"
same_text "body" "$FX/want" 1 .body
expect "state" "$(jq -r '.issues["1"].state' "$FAKE_GH_STATE")" open
expect "labels" "$(labels_of 1)" factory:needs-refinement
expect "title" "$(jq -r '.issues["1"].title' "$FAKE_GH_STATE")" Queue

in_clone /dev/null bash "$QUEUE" close 4
expect_status 0
expect "state" "$(jq -r '.issues["4"].state' "$FAKE_GH_STATE")" closed
expect "reason" "$(jq -r '.issues["4"].state_reason' "$FAKE_GH_STATE")" completed
expect "state of the other" "$(jq -r '.issues["1"].state' "$FAKE_GH_STATE")" open

# Not an open queue issue.
for n in 2 3; do
  for cmd in update close; do
    : > "$FAKE_GH_LOG"
    in_clone "$(body_of 'overwrite')" bash "$QUEUE" "$cmd" "$n"
    expect_status 1
    [ "$(jq -s '[.[] | select(.method != "GET")] | length' "$FAKE_GH_LOG")" = 0 ] || fail "$cmd $n wrote: $(cat "$FAKE_GH_LOG")"
  done
done
expect "body 2" "$(jq -r '.issues["2"].body' "$FAKE_GH_STATE")" "body 2"
expect "state 2" "$(jq -r '.issues["2"].state' "$FAKE_GH_STATE")" open
expect "body 3" "$(jq -r '.issues["3"].body' "$FAKE_GH_STATE")" "body 3"

# A number that isn't one: nothing is called.
: > "$FAKE_GH_LOG"
for n in "" 0 -1 +1 01 1.5 abc "1 " " 1" $'1\n' $'1\t' $'\xff' $'1\xff' 1e1 0x1 "1;ls" 99999999999999999999 "../1"; do
  for cmd in update close; do
    in_clone "$(body_of 'overwrite')" bash "$QUEUE" "$cmd" "$n"
    expect_status 1
    no_calls
  done
done
exit 0
