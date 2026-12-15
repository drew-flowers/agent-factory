#!/usr/bin/env bash
# #429: The gate flags a line of a PR body only when the line starts with "factory-choice:", exactly. Into
# milestone-2, for a risk:low issue, the gate makes no flag for a body with no such line:
# - empty and null: the body is empty, or null as GitHub gives a PR with no body. The gate refuses such a PR, since
#   its body doesn't close the issue, so each also runs on the PR once it is merged, where the gate gives its flags
#   with no such rule.
# - indented: the line starts with two spaces, or with a tab.
# - quote: the line is in a quote, "> factory-choice: x".
# - case: "Factory-choice: x" and "FACTORY-CHOICE: x".
# - later: the prefix is later in the line: "see factory-choice: x", and a list item "- factory-choice: x".
# - no colon: "factory-choice x".
# A line inside a fenced code block is a line of the body as any other, so the gate flags it (fenced).
source "$(dirname "$0")/429-lib.sh"
ch_fixture

# no_choice <case> <body>: into milestone-2 the gate makes no flag, for a PR that it would merge and for the same PR
# once merged.
no_choice() {
  ch_pr milestone-2 "$2"
  fx_gate 9 --dry-run
  expect_status 0
  expect_line "GATE: WOULD MERGE into milestone-2"
  ch_expect "$1" ch_flags
  ch_merged
  fx_gate 9 --dry-run
  expect_status 0
  expect_line "GATE: ALREADY MERGED"
  ch_expect "$1-merged" ch_flags
}

# no_choice_unmerged <case> <body>: the body doesn't close issue 5, so the gate refuses the PR, with no flag. Once
# the PR is merged, the gate makes no flag.
no_choice_unmerged() {
  ch_pr milestone-2 "$2"
  fx_gate 9 --dry-run
  expect_status 1
  ch_expect "$1" ch_flags
  ! grep -qF "factory-choice" "$OUT" || fail "case $1: the gate's output names factory-choice"
  ch_merged
  fx_gate 9 --dry-run
  expect_status 0
  expect_line "GATE: ALREADY MERGED"
  ch_expect "$1-merged" ch_flags
  ! grep -qF "factory-choice" "$OUT" || fail "case $1-merged: the gate's output names factory-choice"
}

no_choice_unmerged empty '""'
no_choice_unmerged null null
no_choice indented "$(ch_body $'Closes #5\n  factory-choice: x\n\tfactory-choice: y\n')"
no_choice quote "$(ch_body $'Closes #5\n> factory-choice: x\n')"
no_choice case "$(ch_body $'Closes #5\nFactory-choice: x\nFACTORY-CHOICE: y\n')"
no_choice later "$(ch_body $'Closes #5\nsee factory-choice: x\n- factory-choice: y\n')"
no_choice no-colon "$(ch_body $'Closes #5\nfactory-choice x\n')"

ch_pr milestone-2 "$(ch_body $'Closes #5\n\n```\nfactory-choice: in a fence\n```\n')"
fx_gate 9 --dry-run
expect_status 0
expect_line "GATE: WOULD MERGE into milestone-2"
ch_expect fenced ch_flags "factory-choice: in a fence"
exit 0
