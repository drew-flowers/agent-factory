#!/usr/bin/env bash
# #218: Given queue.sh new with no --source, or with a value other than run, probe, reading or owner, then it creates
# nothing, not even the label, and exits 1.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/218-lib.sh"
repo_218
body="$(body_of 'text')"
in_clone "$body" bash "$QUEUE" new "No source"
expect_status 1
no_calls
for v in "" other Run RUN "run " " run" $'run\n' "run,probe" "-x" "--source" "owner;ls" "0" $'\xff' "runs" "own"; do
  in_clone "$body" bash "$QUEUE" new --source "$v" "Bad source"
  expect_status 1
  no_calls
done
in_clone "$body" bash "$QUEUE" new --source
expect_status 1
no_calls
in_clone "$body" bash "$QUEUE" new --source run --source bogus "Twice"
expect_status 1
no_calls
expect "issues" "$(n_issues)" 0
expect "labels" "$(jq '.labels | length' "$FAKE_GH_STATE")" 0
exit 0
