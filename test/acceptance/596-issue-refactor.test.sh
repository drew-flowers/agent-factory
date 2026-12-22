#!/usr/bin/env bash
# #596: issue.sh new --refactor creates the issue with the labels factory:refactor, factory:ready and its risk label,
# and makes the label factory:refactor when the repo lacks it. With --no-lock, --light or --type bug, it refuses,
# exits 1 and changes nothing.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/218-lib.sh"
source "$(dirname "$0")/219-lib.sh"
repo_218
body="$FX/goal"
printf '## Goal\nMove code.\n' > "$body"

for other in "--no-lock" "--light" "--type bug"; do
  # shellcheck disable=SC2086 # "--type bug" is two arguments.
  in_clone "$body" bash "$ISSUE" new --refactor $other --risk low "Refused"
  expect_status 1
  no_calls
  # shellcheck disable=SC2086
  in_clone "$body" bash "$ISSUE" new $other --risk low --refactor "Refused"
  expect_status 1
  no_calls
done

in_clone "$body" bash "$ISSUE" new --refactor --milestone 17 --risk high "Split the parser"
expect_status 0
expect "stdout" "$(<"$FX/stdout")" 1
expect "label in the repo" "$(jq '.labels | has("factory:refactor")' "$FAKE_GH_STATE")" true
expect "labels" "$(labels_csv 1)" factory:ready,factory:refactor,risk:high,
expect "milestone" "$(jq -r '.issues["1"].milestone.number' "$FAKE_GH_STATE")" 17

# The repo has the label now.
in_clone "$body" bash "$ISSUE" new --risk low --refactor "Split it again"
expect_status 0
expect "labels" "$(labels_csv 2)" factory:ready,factory:refactor,risk:low,
exit 0
