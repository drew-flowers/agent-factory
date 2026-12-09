#!/usr/bin/env bash
# #218: Given issue.sh edit <N> --risk <low|high> with a body on standard input, then the issue has that body, the
# label factory:ready, and that risk label, and no other risk: label. Its other labels stay. Given issue.sh unready <N>,
# the issue loses factory:ready and keeps the rest. Given issue.sh replace <N> <M>, issue N has the comment
# "Replaced by #M", and is closed.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/218-lib.sh"
repo_218
add_issue 1 open "Edit me" risk:low factory:no-lock
add_issue 2 open "Edit me too" risk:high risk:low factory:ready type:bug
add_issue 3 open "No labels"
add_issue 4 open "Other issue" factory:ready risk:low

in_clone "$(body_of $'New body\n')" bash "$ISSUE" edit 1 --risk high
expect_status 0
printf 'New body\n' > "$FX/want"
same_text "body" "$FX/want" 1 .body
expect "labels" "$(labels_of 1 | tr '\n' ,)" factory:no-lock,factory:ready,risk:high,

in_clone "$(body_of 'Second')" bash "$ISSUE" edit 2 --risk low
expect_status 0
expect "labels" "$(labels_of 2 | tr '\n' ,)" factory:ready,risk:low,type:bug,

in_clone "$(body_of 'Third')" bash "$ISSUE" edit 3 --risk low
expect_status 0
expect "labels" "$(labels_of 3 | tr '\n' ,)" factory:ready,risk:low,
expect "title kept" "$(jq -r '.issues["3"].title' "$FAKE_GH_STATE")" "No labels"
expect "other issue" "$(labels_of 4 | tr '\n' ,)" factory:ready,risk:low,
expect "other body" "$(jq -r '.issues["4"].body' "$FAKE_GH_STATE")" "body 4"

# Hostile bodies, and an empty one.
for k in $(seq 1 "$HOSTILE"); do
  hostile "$k" > "$FX/text"
  in_clone "$FX/text" bash "$ISSUE" edit 1 --risk low
  expect_status 0
  same_text "body $k" "$FX/text" 1 .body
done
in_clone /dev/null bash "$ISSUE" edit 1 --risk high
expect_status 0
: > "$FX/want"
same_text "empty body" "$FX/want" 1 .body

# Refusals.
: > "$FAKE_GH_LOG"
for r in "" medium LOW "low " $'\xff'; do
  in_clone "$(body_of 'x')" bash "$ISSUE" edit 1 --risk "$r"
  expect_status 1
  no_calls
done
in_clone "$(body_of 'x')" bash "$ISSUE" edit 1
expect_status 1
no_calls
in_clone "$(body_of 'x')" bash "$ISSUE" edit --risk low
expect_status 1
no_calls
for n in "" 0 -1 +1 01 1.5 abc "1 " $'1\n' $'\xff' 99999999999999999999; do
  in_clone "$(body_of 'x')" bash "$ISSUE" edit "$n" --risk low
  expect_status 1
  no_calls
  in_clone /dev/null bash "$ISSUE" unready "$n"
  expect_status 1
  no_calls
  in_clone /dev/null bash "$ISSUE" replace "$n" 1
  expect_status 1
  no_calls
  in_clone /dev/null bash "$ISSUE" replace 1 "$n"
  expect_status 1
  no_calls
done
in_clone "$(body_of $'\xff')" bash "$ISSUE" edit 1 --risk low
expect_status 1
no_calls
printf 'a\0b' > "$FX/nul"
in_clone "$FX/nul" bash "$ISSUE" edit 1 --risk low
expect_status 1
no_calls

# unready.
in_clone /dev/null bash "$ISSUE" unready 2
expect_status 0
expect "labels" "$(labels_of 2 | tr '\n' ,)" risk:low,type:bug,
expect "state" "$(jq -r '.issues["2"].state' "$FAKE_GH_STATE")" open
expect "other issue" "$(labels_of 4 | tr '\n' ,)" factory:ready,risk:low,
# An issue that isn't ready: nothing to take away.
in_clone /dev/null bash "$ISSUE" unready 2
expect_status 0
expect "labels" "$(labels_of 2 | tr '\n' ,)" risk:low,type:bug,

# replace.
in_clone /dev/null bash "$ISSUE" replace 4 3
expect_status 0
expect "comments" "$(jq -c '[.comments["4"][].body]' "$FAKE_GH_STATE")" '["Replaced by #3"]'
expect "state" "$(jq -r '.issues["4"].state' "$FAKE_GH_STATE")" closed
expect "other state" "$(jq -r '.issues["3"].state' "$FAKE_GH_STATE")" open
expect "other comments" "$(jq -c '.comments["3"]' "$FAKE_GH_STATE")" null
exit 0
