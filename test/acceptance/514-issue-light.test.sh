#!/usr/bin/env bash
# #514: issue.sh new --light creates the issue with the labels factory:light and factory:no-lock, with the other labels
# that issue.sh new gives, and makes the label factory:light when the repo lacks it. --light --no-lock gives the same
# labels as --light alone. issue.sh new with no --light gives no factory:light label.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/218-lib.sh"
source "$(dirname "$0")/219-lib.sh"
repo_218
body="$FX/goal"
printf '## Goal\nReword it.\n' > "$body"

# has_repo_label <name>: print true when the repo has the label, otherwise false.
has_repo_label() { jq --arg l "$1" '.labels | has($l)' "$FAKE_GH_STATE"; }

# A refusal with --light changes nothing: no issue, and no label made.
in_clone "$body" bash "$ISSUE" new --light --risk medium "Bad risk"
expect_status 1
no_calls
expect "label made by a refusal" "$(has_repo_label factory:light)" false

# An issue with no --light makes no factory:light label in a repo that lacks it.
in_clone "$body" bash "$ISSUE" new --no-lock --risk low "Prose first"
expect_status 0
expect "label made" "$(has_repo_label factory:light)" false
expect "labels" "$(labels_csv 1)" factory:no-lock,factory:ready,risk:low,

# The repo lacks the label: --light makes it, and gives the issue both labels with the others.
in_clone "$body" bash "$ISSUE" new --light --milestone 15 --risk low "Light"
expect_status 0
expect "stdout" "$(<"$FX/stdout")" 2
expect "label in the repo" "$(has_repo_label factory:light)" true
expect "labels" "$(labels_csv 2)" factory:light,factory:no-lock,factory:ready,risk:low,
expect "milestone" "$(jq -r '.issues["2"].milestone.number' "$FAKE_GH_STATE")" 15
same_text "body" "$body" 2 .body

# The repo has the label now: --light uses it.
in_clone "$body" bash "$ISSUE" new --risk high --light "Light again"
expect_status 0
expect "stdout" "$(<"$FX/stdout")" 3
expect "labels" "$(labels_csv 3)" factory:light,factory:no-lock,factory:ready,risk:high,

# --light with --no-lock, in either order, gives the same labels as --light alone.
in_clone "$body" bash "$ISSUE" new --light --no-lock --risk low "Light no-lock"
expect_status 0
expect "labels" "$(labels_csv 4)" factory:light,factory:no-lock,factory:ready,risk:low,
in_clone "$body" bash "$ISSUE" new --no-lock --risk low --light "No-lock light"
expect_status 0
expect "labels" "$(labels_csv 5)" factory:light,factory:no-lock,factory:ready,risk:low,

# --light with --type bug keeps type:bug.
in_clone "$body" bash "$ISSUE" new --light --type bug --risk low "Light bug"
expect_status 0
expect "labels" "$(labels_csv 6)" factory:light,factory:no-lock,factory:ready,risk:low,type:bug,

exit 0
