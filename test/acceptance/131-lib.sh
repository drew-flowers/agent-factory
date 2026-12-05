# shellcheck shell=bash
# For the #131 tests. Source it after test/lib/factory.sh.
# H1 is a head of PR 9 with a pass verdict. H2 is a later head with no verdict of its own.

# stanzas <n>: print <n> stanzas of the same 4 lines, with a blank line after each.
stanzas() {
  local i
  for ((i = 0; i < $1; i++)); do printf '[user]\nshell = /bin/sh\nhome = /srv\nuid = 1000\n\n'; done
}

# same_lines <n>: print <n> lines that are all "x = 1".
same_lines() {
  local i
  for ((i = 0; i < $1; i++)); do echo 'x = 1'; done
}

# add_line <file> <after> <text>: add the line <text> after line <after> of <file> in the clone.
add_line() {
  local f="$WORK/$1"
  { head -n "$2" "$f"; printf '%s\n' "$3"; tail -n +"$(($2 + 1))" "$f"; } > "$FX/add_line.tmp" || fail "add_line"
  mv "$FX/add_line.tmp" "$f"
}

# h1 <file> <after> <text>: with a repo from fx_repo with AUTO_MERGE on, commit <file> as the clone holds it to
# main, and open PR 9 for the risk:low issue 5. The PR's first commit locks the tests. Its second, H1, adds the
# line <text> after line <after> of <file>. H1 has a pass verdict, and the gate would merge the PR. Sets LOCKED
# (the first commit) and OLD_HEAD (H1), and leaves the clone on the PR's branch.
h1() {
  fx_commit main "Add $1"
  fx_issue_branch 5
  fx_write_test 5 'exit 0'
  fx_commit_here "Add acceptance tests for #5"
  fx_lock_ref tag acceptance/5
  LOCKED="$(git -C "$WORK" rev-parse HEAD)"
  add_line "$1" "$2" "$3"
  fx_commit_here "Implement #5"
  fx_pr_open 5 9
  OLD_HEAD="$HEAD_SHA"
  fx_gate 9 --dry-run
  [ "$STATUS" = 0 ] || fail "setup: the gate doesn't pass H1"
  g switch -q "$BRANCH"
}

# instead_of_h1: put the PR's branch back on the commit that locks the tests, to build H2 in place of H1.
instead_of_h1() { g reset -q --hard "$LOCKED"; }

# moved_base <file> <line> <text>: on main, set line <line> of <file> to <text>, then rebase the PR's branch onto
# main.
moved_base() {
  g switch -q --detach origin/main
  sed "$2s/.*/$3/" "$WORK/$1" > "$FX/moved_base.tmp" || fail "sed"
  mv "$FX/moved_base.tmp" "$WORK/$1"
  fx_commit main "A newer change on main"
  g switch -q "$BRANCH"
  g rebase -q origin/main
}

# short_id <commit>: the id of the commit's patch against main, with 3 lines of context, from
# git patch-id --verbatim.
short_id() {
  local from
  from="$(git -C "$WORK" merge-base origin/main "$1")" || fail "merge-base"
  git -C "$WORK" diff "$from" "$1" | git -C "$WORK" patch-id --verbatim | cut -d' ' -f1
}

# same_short_patch: with 3 lines of context, H1's patch and H2's are the same. So the test tells a gate that
# compares each changed file whole from one that compares the hunks.
same_short_patch() {
  [ "$(short_id "$OLD_HEAD")" = "$(short_id "$NEW_HEAD")" ] \
    || fail "setup: with 3 lines of context, H2's patch isn't H1's"
}

# h2: commit what the clone holds, if it changed, and make the clone's HEAD the PR's head on origin and on the
# fake GitHub. The only verdict stays the pass for H1. Sets NEW_HEAD.
h2() {
  [ -z "$(git -C "$WORK" status --porcelain)" ] || fx_commit_here "Change #5"
  NEW_HEAD="$(git -C "$WORK" rev-parse HEAD)"
  [ "$NEW_HEAD" != "$OLD_HEAD" ] || fail "setup: the head didn't move"
  g push -q -f origin "$BRANCH"
  git -C "$ORIGIN" update-ref refs/pull/9/head "$NEW_HEAD" || fail "update-ref"
  g switch -q --detach origin/main
  fx_state --arg sha "$NEW_HEAD" '.pulls["9"].head.sha = $sha'
}

# expect_no_carry: the gate, run for real, exits 1 with the one reason "- no verdict for <H2>: run verify-pr".
# It carries no verdict over, and the PR doesn't merge.
expect_no_carry() {
  fx_gate 9
  ! grep -qF "verdict carried" "$OUT" || fail "the gate carried the verdict over to H2"
  expect_one_refusal "- no verdict for $NEW_HEAD: run verify-pr"
  state_is '.pulls["9"].merged == false'
}
