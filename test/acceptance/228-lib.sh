# shellcheck shell=bash
# For the #228 tests: issue 5, labelled factory:no-lock, with no lock tag on origin, and PR 9 for it that changes
# only Markdown files and files in EVALS_DIR. Source test/lib/factory.sh first.

# nolock_repo [AUTO_MERGE]: fx_repo main <AUTO_MERGE>, then notes/guide.md, evals/old.json, tool.sh and a test,
# test/unit/tool.test.sh, on main besides fx_repo's README.md, and milestone-2 from main. The test is there so that
# the check reports a result: the gate refuses when the check reports none.
nolock_repo() {
  fx_repo main "${1:-off}"
  fx_on main
  mkdir -p "$WORK/notes" "$WORK/evals" "$WORK/test/unit"
  printf '#!/usr/bin/env bash\nexit 0\n' > "$WORK/test/unit/tool.test.sh"
  echo "# Guide" > "$WORK/notes/guide.md"
  echo '{"case": 0}' > "$WORK/evals/old.json"
  printf '#!/usr/bin/env bash\necho a tool\n' > "$WORK/tool.sh"
  fx_commit main "Add prose, evals and a tool"
  fx_branch milestone-2
}

# nolock_branch <base>: start branch issue-5-change from <base> in the clone, and change only prose and evals: a
# line more in README.md and notes/guide.md, and a new evals/new.json. Nothing is committed yet, so the caller
# can change more files first.
nolock_branch() {
  fx_issue_branch 5 "$1"
  echo "more prose" >> "$WORK/README.md"
  echo "more guidance" >> "$WORK/notes/guide.md"
  echo '{"case": 1}' > "$WORK/evals/new.json"
}

# nolock_open <base> [verdict]: commit every change in the clone, push the branch and open PR 9 into <base>.
# Issue 5 is labelled risk:low, factory:review and factory:no-lock. Into milestone-2, it's in milestone 2. The PR
# has one comment, "factory-verdict: <verdict> <head> none", pass by default. Sets HEAD_SHA.
nolock_open() {
  fx_commit_here "Change the prose for #5"
  fx_pr_open 5 9 "$1"
  fx_state '.issues["5"].labels = [{name: "risk:low"}, {name: "factory:review"}, {name: "factory:no-lock"}]'
  [ "$1" = main ] || fx_state '.issues["5"].milestone = {number: 2, title: "Two"}'
  fx_verdicts 9 "factory-verdict: ${2:-pass} $HEAD_SHA none"
}

# nolock_labels <name>...: issue 5's labels are these, in place of the ones nolock_open gave it.
nolock_labels() {
  local names
  names="$(jq -n '$ARGS.positional | map({name: .})' --args "$@")" || fail "jq: labels"
  fx_state --argjson l "$names" '.issues["5"].labels = $l'
}

# expect_flags <line>...: the gate merged PR 9 into milestone-2, and flagged exactly these lines, in any order, in
# its output. The factory-flags: comment names each, and issue 5 has factory:flagged and is closed.
expect_flags() {
  local got want line
  expect_status 0
  expect_line "GATE: MERGED into milestone-2"
  state_is '.pulls["9"].merged == true'
  state_is '.issues["5"].labels | map(.name) | index("factory:flagged") != null'
  state_is '.issues["5"].state == "closed"'
  got="$(sed -n '/^flags for the milestone review:$/,/^GATE:/p' "$OUT" | grep -E '^- ' | sed 's/[[:space:]]*$//' | sort)"
  want="$(printf '%s\n' "$@" | sort)"
  [ "$got" = "$want" ] || fail "expected the flags: $(printf '%s; ' "$@")got: $got"
  for line in "$@"; do
    fx_comments 9 | grep '^"factory-flags:' | grep -qF -- "${line#- }" \
      || fail "the factory-flags: comment doesn't hold: ${line#- }"
  done
}

# expect_refused: the gate, run for real, exited 1, said NOT READY, and PR 9 didn't merge.
expect_refused() {
  expect_status 1
  expect_line "GATE: NOT READY"
  state_is '.pulls["9"].merged == false'
}

# expect_reason_names <path> [regex]: a reason, a line "- ...", names <path>, and that line matches the
# case-insensitive extended regex <regex> if given.
expect_reason_names() {
  local hits
  hits="$(grep -E '^- ' "$OUT" | grep -F -- "$1")" || fail "no reason names $1"
  [ $# -lt 2 ] || grep -qiE -- "$2" <<<"$hits" || fail "the reason that names $1 doesn't match /$2/: $hits"
}
