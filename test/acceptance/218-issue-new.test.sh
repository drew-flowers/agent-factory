#!/usr/bin/env bash
# #218: Given issue.sh new --milestone <M> --risk <low|high> "<title>" with a body on standard input, then the new issue
# is in milestone M, with the labels factory:ready and risk:<level>, and has the title and the body as given. The
# script prints its number. With no --milestone, the issue has no milestone. With --type bug, the repo has the label
# type:bug, and the issue has it. A risk other than low or high, a milestone that isn't a whole number above 0, a
# type other than bug, or text that GitHub can't hold, creates nothing and exits 1.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/218-lib.sh"
source "$(dirname "$0")/219-lib.sh"
repo_218
# The body that most cases use. body_of's file changes with each call, so this one has its own.
body="$FX/goal"
printf '## Goal\nDo it.\n' > "$body"
in_clone "$body" bash "$ISSUE" new --milestone 9 --risk low "First"
expect_status 0
expect "stdout" "$(<"$FX/stdout")" 1
expect "milestone" "$(jq -r '.issues["1"].milestone.number' "$FAKE_GH_STATE")" 9
expect "labels" "$(labels_csv 1)" factory:ready,risk:low,
printf '## Goal\nDo it.\n' > "$FX/want"
same_text "body" "$FX/want" 1 .body
expect "title" "$(jq -r '.issues["1"].title' "$FAKE_GH_STATE")" First

in_clone "$body" bash "$ISSUE" new --risk high --milestone 12 "Second"
expect_status 0
expect "stdout" "$(<"$FX/stdout")" 2
expect "milestone" "$(jq -r '.issues["2"].milestone.number' "$FAKE_GH_STATE")" 12
expect "labels" "$(labels_csv 2)" factory:ready,risk:high,

# No milestone.
in_clone "$body" bash "$ISSUE" new --risk high "No milestone"
expect_status 0
expect "stdout" "$(<"$FX/stdout")" 3
expect "milestone" "$(jq -c '.issues["3"].milestone' "$FAKE_GH_STATE")" null
expect "labels" "$(labels_csv 3)" factory:ready,risk:high,
expect "type label not made" "$(jq '.labels | has("type:bug")' "$FAKE_GH_STATE")" false

# A bug.
in_clone "$body" bash "$ISSUE" new --type bug --risk low --milestone 9 "A bug"
expect_status 0
expect "stdout" "$(<"$FX/stdout")" 4
expect "type label in the repo" "$(jq -r '.labels["type:bug"].name' "$FAKE_GH_STATE")" type:bug
expect "labels" "$(labels_csv 4)" factory:ready,risk:low,type:bug,
# With the label already in the repo.
in_clone "$body" bash "$ISSUE" new --type bug --risk high "Another bug"
expect_status 0
expect "labels" "$(labels_csv 5)" factory:ready,risk:high,type:bug,

# Hostile titles and bodies arrive as they are, with no source line added to the body.
n=5
for k in $(seq 1 "$HOSTILE"); do
  hostile "$k" > "$FX/text"
  if [ "$k" != 7 ]; then
    IFS= read -r -d '' title < "$FX/text" || true
    in_clone "$body" bash "$ISSUE" new --milestone 3 --risk low "$title"
    expect_status 0
    n=$((n + 1))
    same_text "title $k" "$FX/text" "$n" .title
  fi
  in_clone "$FX/text" bash "$ISSUE" new --milestone 3 --risk low "Body $k"
  expect_status 0
  n=$((n + 1))
  same_text "body $k" "$FX/text" "$n" .body
done

# Refusals: nothing is called.
: > "$FAKE_GH_LOG"
before="$(n_issues)"
for r in "" medium LOW High "low " " low" $'low\n' "low,high" "0" "-x" $'\xff' "risk:low"; do
  in_clone "$body" bash "$ISSUE" new --risk "$r" "Bad risk"
  expect_status 1
  no_calls
done
in_clone "$body" bash "$ISSUE" new "No risk"
expect_status 1
no_calls
in_clone "$body" bash "$ISSUE" new --risk
expect_status 1
no_calls
for m in "" 0 -1 +9 09 9.5 abc "9 " " 9" $'9\n' $'\xff' 0x9 1e1 "9;ls" 99999999999999999999 "none" "*"; do
  in_clone "$body" bash "$ISSUE" new --milestone "$m" --risk low "Bad milestone"
  expect_status 1
  no_calls
done
for t in "" feature Bug BUG "bug " "bug,x" "-x"; do
  in_clone "$body" bash "$ISSUE" new --type "$t" --risk low "Bad type"
  expect_status 1
  no_calls
done
for text in $'\xff\xfe' $'ok\xc3' $'\xc0\xaf'; do
  in_clone "$(body_of "$text")" bash "$ISSUE" new --risk low "Bad body"
  expect_status 1
  no_calls
  in_clone "$body" bash "$ISSUE" new --risk low "Bad title $text"
  expect_status 1
  no_calls
done
printf 'a\0b' > "$FX/nul"
in_clone "$FX/nul" bash "$ISSUE" new --risk low "NUL body"
expect_status 1
no_calls
for t in "" " " $'\n'; do
  in_clone "$body" bash "$ISSUE" new --risk low "$t"
  expect_status 1
  no_calls
done
in_clone "$body" bash "$ISSUE" new --risk low
expect_status 1
no_calls
in_clone "$body" bash "$ISSUE" new --risk low one two
expect_status 1
no_calls
expect "issues" "$(n_issues)" "$before"
exit 0
