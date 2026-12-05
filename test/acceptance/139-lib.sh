# shellcheck shell=bash
# For the #139 tests. Source it after test/lib/factory.sh.
# "The lock commit" is the commit that acceptance/5 names on origin. "The first commit" is the oldest commit on the
# line of first parents from the PR's head back to the base. "An order refusal" is a refusal that says the first
# commit of the branch isn't the first lock. The issue is 5, its branch is issue-5-change, and its PR is 9.

# lock_on_base <base> [plain|annotated] [test body]: make the lock commit on top of <base>'s tip on origin, away
# from the issue branch. It changes only issue 5's acceptance test, to <test body> ("exit 0" unless given).
# acceptance/5 names it on origin, as a plain tag or an annotated one (plain unless given). Sets LOCK, and leaves
# the clone detached at the lock commit.
lock_on_base() {
  g fetch -q origin
  g switch -q --detach "origin/$1"
  fx_write_test 5 "${3:-exit 0}"
  fx_commit_here "Add acceptance tests for #5"
  LOCK="$(git -C "$WORK" rev-parse HEAD)"
  if [ "${2:-plain}" = annotated ]; then
    fx_lock_ref tag acceptance/5
  else
    g push -q origin HEAD:refs/tags/acceptance/5
  fi
  [ "$(fx_tag acceptance/5)" = "$LOCK" ] || fail "setup: acceptance/5 isn't the lock commit on origin"
}

# milestone_base <M>: origin gets the branch milestone-<M>, with a commit that main lacks.
milestone_base() {
  fx_branch "milestone-$1"
  fx_on "milestone-$1"
  echo "work of milestone $1" > "$WORK/milestone-$1.txt"
  fx_commit "milestone-$1" "Work of milestone $1"
}

# in_milestone <M>: issue 5 belongs to milestone <M>. Call it after fx_pr_open, which clears the milestone.
in_milestone() { fx_state --argjson m "$1" '.issues["5"].milestone = {number: $m, title: "Milestone \($m)"}'; }

# base_moves <base>: <base> gets a new commit on origin, to a file that the PR doesn't change.
base_moves() {
  fx_on "$1"
  echo "a newer change $RANDOM" >> "$WORK/newer-on-$1.txt"
  fx_commit "$1" "A newer change on $1"
}

# first_commit <base>: the first commit of PR 9's branch, whose head is HEAD_SHA, as origin has <base>.
first_commit() {
  git -C "$WORK" fetch -q origin || fail "fetch"
  git -C "$WORK" rev-list --first-parent "$HEAD_SHA" "^origin/$1" | tail -n 1
}

# order_refusals: print the gate's order refusals: its reasons that say the first commit of the branch isn't the
# first lock.
order_refusals() {
  grep -E '^- ' "$OUT" | grep -iE "first commit of the branch (isn.?t|is not) the first lock"
}

# expect_order_refusal: the gate exited 1, said NOT READY, and gave an order refusal.
expect_order_refusal() {
  expect_status 1
  expect_line "GATE: NOT READY"
  order_refusals >/dev/null || fail "the gate gave no order refusal"
}

# expect_no_order_refusal <base>: the gate gave no order refusal, and would merge the PR into <base>.
expect_no_order_refusal() {
  if order_refusals >/dev/null; then fail "the gate gave an order refusal"; fi
  expect_status 0
  expect_line "GATE: WOULD MERGE into $1"
}
