# shellcheck shell=bash
# For the #121 tests. Source it after test/lib/factory.sh.
# "The old head" is a commit with a pass verdict. "The new head" is the PR's head, which has no verdict of its own.

# app_py [indent] [end]: print the PR's app.py. Its line "return True" gets <indent>, 8 spaces unless given,
# and <end> after it.
app_py() {
  printf 'def allowed(user):\n    if user.admin:\n        audit(user)\n%sreturn True%s\n    return False\n' \
    "${1-        }" "${2-}"
}

# old_head: a repo with AUTO_MERGE on, and PR 9 for the risk:low issue 5 at the old head. main has app.py, with
# the lines "def allowed(user):" and "    return False". The PR adds 3 lines to app.py, as app_py prints it, and
# adds notes.txt, with the lines "one" and "two". Every line ends in LF. The gate would merge the PR.
# Sets OLD_HEAD, and leaves the clone on the PR's branch.
old_head() {
  fx_repo main on
  printf 'def allowed(user):\n    return False\n' > "$WORK/app.py"
  fx_commit main "Add app.py"
  fx_issue_branch 5
  fx_write_test 5 'exit 0'
  fx_commit_here "Add acceptance tests for #5"
  fx_lock_ref tag acceptance/5
  app_py > "$WORK/app.py"
  printf 'one\ntwo\n' > "$WORK/notes.txt"
  fx_commit_here "Implement #5"
  fx_pr_open 5 9
  OLD_HEAD="$HEAD_SHA"
  fx_gate 9 --dry-run
  [ "$STATUS" = 0 ] || fail "setup: the gate doesn't pass the old head"
  g switch -q "$BRANCH"
}

# new_head [option]: make the clone's HEAD the PR's new head, on origin and on the fake GitHub. The only verdict
# stays the pass for the old head. With <option>, a git diff option that hides a kind of white space (-w, or
# --ignore-blank-lines), the heads must differ, and only in what the option hides. Sets NEW_HEAD.
new_head() {
  NEW_HEAD="$(git -C "$WORK" rev-parse HEAD)"
  [ "$NEW_HEAD" != "$OLD_HEAD" ] || fail "setup: the head didn't move"
  if [ -n "${1:-}" ]; then
    git -C "$WORK" diff "$OLD_HEAD" "$NEW_HEAD" | grep -q '^@@' || fail "setup: the new head has the old head's files"
    ! git -C "$WORK" diff "$1" "$OLD_HEAD" "$NEW_HEAD" | grep -q '^@@' \
      || fail "setup: the new head differs from the old head in more than white space ($1)"
  fi
  g push -q -f origin "$BRANCH"
  git -C "$ORIGIN" update-ref refs/pull/9/head "$NEW_HEAD" || fail "update-ref"
  g switch -q --detach origin/main
  fx_state --arg sha "$NEW_HEAD" '.pulls["9"].head.sha = $sha'
}

# moved_base: move main in files that the PR doesn't change, then rebase the PR's branch onto it.
moved_base() {
  g switch -q --detach origin/main
  echo "a newer change on main" > "$WORK/newer.txt"
  echo "a newer product" > "$WORK/README.md"
  fx_commit main "A newer change on main"
  g switch -q "$BRANCH"
  g rebase -q origin/main
}

# expect_no_verdict: the gate, run for real, exits 1 with the one reason "- no verdict for <new head>: run
# verify-pr". It carries no verdict over, and the PR doesn't merge.
expect_no_verdict() {
  fx_gate 9
  expect_one_refusal "- no verdict for $NEW_HEAD: run verify-pr"
  ! grep -qF "verdict carried" "$OUT" || fail "the gate carried the verdict over to $NEW_HEAD"
  state_is '.pulls["9"].merged == false'
}
