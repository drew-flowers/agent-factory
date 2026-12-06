# shellcheck shell=bash
# For the #214 tests. Source it after test/lib/factory.sh.

# sized_pr <base> <acceptance dir> <acceptance lines> [<file> <lines>]...: open PR 9 for the risk:low issue 5
# into <base>. Its first commit locks the acceptance test <acceptance dir>/5.test.sh, <acceptance lines> lines
# long. Its second commit adds each <file> with <lines> lines. The PR has a pass verdict for its head. Sets
# HEAD_SHA.
sized_pr() {
  local base="$1" dir="${2%/}" n="$3" i
  shift 3
  fx_issue_branch 5 "$base"
  mkdir -p "$WORK/$dir"
  { printf '#!/usr/bin/env bash\nexit 0\n'; for ((i = 3; i <= n; i++)); do echo "# line $i"; done; } > "$WORK/$dir/5.test.sh"
  [ "$(wc -l < "$WORK/$dir/5.test.sh")" -eq "$n" ] || fail "setup: the acceptance test isn't $n lines"
  fx_commit_here "Add acceptance tests for #5"
  fx_lock_ref tag acceptance/5
  while [ $# -ge 2 ]; do
    mkdir -p "$(dirname "$WORK/$1")"
    fx_lines "$2" > "$WORK/$1"
    shift 2
  done
  fx_commit_here "Implement #5"
  fx_pr_open 5 9 "$base"
}

# milestone_pr: point PR 9 at milestone-2, and put issue 5 in milestone 2. Run it after sized_pr with milestone-2.
milestone_pr() {
  fx_state '.issues["5"].milestone = {number: 2, title: "Two"} | .pulls["9"].base.ref = "milestone-2"'
}

# expect_no_size_reason: the gate's output has no reason or flag for the PR's size.
expect_no_size_reason() {
  ! grep -qF "changed lines is over" "$OUT" || fail "the gate counted the PR as too large"
}

# expect_would_merge: the gate exited 0 with --dry-run, would merge into main, and gave no reason for its size.
expect_would_merge() {
  expect_no_size_reason
  expect_status 0
  expect_line "GATE: WOULD MERGE into main"
}
