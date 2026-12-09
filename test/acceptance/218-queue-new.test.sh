#!/usr/bin/env bash
# #218: Given a repo with no factory:needs-refinement label, when queue.sh new --source <source> "<title>" runs with a
# body on standard input, then the repo has the label. The new issue has the label, no milestone, and that body, and
# the body's last line, on its own, is "factory-source: <source>". The script prints the issue's number. It does the
# same when the repo already has the label.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/218-lib.sh"
repo_218
in_clone "$(body_of $'The idea.\nSecond line.\n')" bash "$QUEUE" new --source run "A title"
expect_status 0
expect "stdout" "$(cat "$FX/stdout")" 1
expect "label created" "$(jq -r '.labels["factory:needs-refinement"].name' "$FAKE_GH_STATE")" factory:needs-refinement
expect "labels" "$(jq -r '.issues["1"].labels | map(.name) | join(",")' "$FAKE_GH_STATE")" factory:needs-refinement
expect "milestone" "$(jq -c '.issues["1"].milestone' "$FAKE_GH_STATE")" null
expect "title" "$(jq -r '.issues["1"].title' "$FAKE_GH_STATE")" "A title"
expect "state" "$(jq -r '.issues["1"].state' "$FAKE_GH_STATE")" open
printf 'The idea.\nSecond line.\nfactory-source: run\n' > "$FX/want"
same_text "body" "$FX/want" 1 .body

# The label exists now: a second issue makes the call again without trouble, and gets the next number.
in_clone "$(body_of 'Another')" bash "$QUEUE" new --source owner "Second"
expect_status 0
expect "stdout" "$(cat "$FX/stdout")" 2
expect "labels" "$(jq -r '.issues["2"].labels | map(.name) | join(",")' "$FAKE_GH_STATE")" factory:needs-refinement
printf 'Another\nfactory-source: owner\n' > "$FX/want"
same_text "body" "$FX/want" 2 .body

# Each source, in either place for the option.
n=2
for s in run probe reading owner; do
  n=$((n + 1))
  in_clone "$(body_of 'text')" bash "$QUEUE" new "T $s" --source "$s"
  expect_status 0
  expect "stdout" "$(cat "$FX/stdout")" "$n"
  printf 'text\nfactory-source: %s\n' "$s" > "$FX/want"
  same_text "body" "$FX/want" "$n" .body
  last="$(jq -r --arg n "$n" '.issues[$n].body | split("\n") | .[-2]' "$FAKE_GH_STATE")"
  expect "last line" "$last" "factory-source: $s"
done

# An empty body gives a body that is only the source line.
in_clone /dev/null bash "$QUEUE" new --source probe "Empty"
expect_status 0
printf 'factory-source: probe\n' > "$FX/want"
same_text "body" "$FX/want" 7 .body
exit 0
