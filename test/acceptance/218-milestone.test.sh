#!/usr/bin/env bash
# #218: Given milestone.sh new "<title>" "<description>", then the repo has an open milestone with that title and
# description, and the script prints its number. Given milestone.sh close <M>, milestone M is closed. A title or a
# description with quotes, a leading dash, newlines or an empty description arrives as it is. A missing title, or text
# that GitHub can't hold, creates nothing and exits 1.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/218-lib.sh"
source "$(dirname "$0")/219-lib.sh"
repo_218
in_clone /dev/null bash "$MILESTONE" new "Progression" "Done when a learner can level up."
expect_status 0
expect "stdout" "$(<"$FX/stdout")" 1
expect "title" "$(jq -r '.milestones["1"].title' "$FAKE_GH_STATE")" Progression
expect "description" "$(jq -r '.milestones["1"].description' "$FAKE_GH_STATE")" "Done when a learner can level up."
expect "state" "$(jq -r '.milestones["1"].state' "$FAKE_GH_STATE")" open

in_clone /dev/null bash "$MILESTONE" new "Second" ""
expect_status 0
expect "stdout" "$(<"$FX/stdout")" 2
expect "empty description" "$(jq -c '.milestones["2"].description' "$FAKE_GH_STATE")" '""'

n=2
for k in $(seq 1 "$HOSTILE"); do
  hostile "$k" > "$FX/text"
  IFS= read -r -d '' text < "$FX/text" || true
  if [ "$k" != 7 ]; then
    in_clone /dev/null bash "$MILESTONE" new "$text" "d"
    expect_status 0
    n=$((n + 1))
    jq -j --arg n "$n" '.milestones[$n].title' "$FAKE_GH_STATE" > "$FX/got"
    cmp -s "$FX/got" "$FX/text" || fail "title $k: got '$(cat "$FX/got")'"
  fi
  in_clone /dev/null bash "$MILESTONE" new "T $k" "$text"
  expect_status 0
  n=$((n + 1))
  jq -j --arg n "$n" '.milestones[$n].description' "$FAKE_GH_STATE" > "$FX/got"
  cmp -s "$FX/got" "$FX/text" || fail "description $k: got '$(cat "$FX/got")'"
done

in_clone /dev/null bash "$MILESTONE" close 1
expect_status 0
expect "closed" "$(jq -r '.milestones["1"].state' "$FAKE_GH_STATE")" closed
expect "other open" "$(jq -r '.milestones["2"].state' "$FAKE_GH_STATE")" open

# Refusals: nothing is called.
: > "$FAKE_GH_LOG"
for m in "" 0 -1 +1 01 1.5 abc "1 " " 1" $'1\n' $'\xff' 0x1 "1;ls" 99999999999999999999; do
  in_clone /dev/null bash "$MILESTONE" close "$m"
  expect_status 1
  no_calls
done
for t in "" " " $'\n'; do
  in_clone /dev/null bash "$MILESTONE" new "$t" "d"
  expect_status 1
  no_calls
done
in_clone /dev/null bash "$MILESTONE" new "Only a title"
expect_status 1
no_calls
in_clone /dev/null bash "$MILESTONE" new "a" "b" "c"
expect_status 1
no_calls
for bad in $'\xff' $'ok\xc3' $'\xc0\xaf'; do
  in_clone /dev/null bash "$MILESTONE" new "Title $bad" "d"
  expect_status 1
  no_calls
  in_clone /dev/null bash "$MILESTONE" new "Title" "d $bad"
  expect_status 1
  no_calls
done
expect "milestones" "$(jq '.milestones | length' "$FAKE_GH_STATE")" "$n"
exit 0
