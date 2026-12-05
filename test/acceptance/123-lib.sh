# shellcheck shell=bash
# For the #123 tests. Source it after test/lib/factory.sh.
# "A first lock" is a lock with the tag acceptance/<N>, not an amendment. "The base" is the branch that the issue's
# PR targets: milestone-<M> when the issue has a milestone, and the trunk when it has none. A first lock "is on the
# base" when its commit is one commit on top of a commit of the base, and changes only files in ACCEPTANCE_DIR.
# The issue is 5, its branch is issue-5-change, and its PR is 9.

# code_commit <name>: on the clone's branch, commit a file outside ACCEPTANCE_DIR.
code_commit() { echo "code: $1" > "$WORK/$1.txt"; fx_commit_here "Code: $1"; }

# tests_commit [text] [verb]: on the clone's branch, commit issue 5's acceptance test, with every other change in
# the clone. The message is "Add acceptance tests for #5", or <verb> in place of "Add". Sets SHA.
tests_commit() {
  fx_write_test 5 "exit 0 # ${1:-the first lock}"
  fx_commit_here "${2:-Add} acceptance tests for #5"
  SHA="$(git -C "$WORK" rev-parse HEAD)"
}

# in_milestone <M>: issue 5 belongs to milestone <M>.
in_milestone() { fx_state --argjson m "$1" '.issues["5"].milestone = {number: $m, title: "Milestone \($m)"}'; }

# base_moves <branch>: <branch> gets a new commit on origin. The clone goes back to the issue branch, if it has one.
base_moves() {
  fx_on "$1"
  echo "a newer change $RANDOM" >> "$WORK/newer-on-$1.txt"
  fx_commit "$1" "A newer change on $1"
  [ -z "${BRANCH:-}" ] || g switch -q "$BRANCH"
}

# ask_lock [workflow]: push the issue branch, then run the lock workflow's script for a created comment on issue 5,
# "factory-lock: <the branch's head>", from an author with write access. As GitHub sends it, the event names the
# issue's milestone and the default branch. RUN_LOCK names the function that runs the script, fx_lock_workflow
# unless a test sets it. Sets SHA to the head, and BEFORE to the number of comments on issue 5 before the run.
ask_lock() {
  local m d
  g push -q -f origin "$BRANCH"
  SHA="$(git -C "$WORK" rev-parse HEAD)"
  BEFORE="$(fx_comments 5 | wc -l)"
  fx_permission builder write
  fx_lock_event created 5 builder "factory-lock: $SHA"
  m="$(jq '.issues["5"].milestone' "$FAKE_GH_STATE")" && d="$(git -C "$ORIGIN" symbolic-ref --short HEAD)" \
    && jq --argjson m "$m" --arg d "$d" '.issue.milestone = $m | .repository.default_branch = $d' \
         "$FX/event.json" > "$FX/event.tmp" && mv "$FX/event.tmp" "$FX/event.json" || fail "can't write the event"
  "${RUN_LOCK:-fx_lock_workflow}" "$@"
}

# expect_locked <tag>: the script made <tag> at SHA on origin, and posted no reply.
expect_locked() {
  expect_status 0
  [ "$(fx_tag "$1")" = "$SHA" ] || fail "origin has no tag $1 at $SHA. The comments: $(fx_comments 5)"
  [ "$(fx_comments 5 | wc -l)" -eq "$BEFORE" ] || fail "the script replied: $(fx_comments 5)"
}

# expect_refused: the script made no tag, and posted one reply, which starts "factory-lock refused:".
# Sets REFUSAL to the reply.
expect_refused() {
  [ -z "$(git -C "$ORIGIN" tag -l 'acceptance/*')" ] || fail "the script made a tag: $(git -C "$ORIGIN" tag -l)"
  [ "$(fx_comments 5 | wc -l)" -eq $((BEFORE + 1)) ] || fail "expected one reply on issue 5, got: $(fx_comments 5)"
  REFUSAL="$(fx_comments 5 | tail -n 1 | jq -r .)"
  case "$REFUSAL" in
    "factory-lock refused:"*) ;;
    *) fail "the reply doesn't start with 'factory-lock refused:': $REFUSAL" ;;
  esac
}

# expect_start_again <text> <base>: <text> tells the builder to start the branch again from <base>.
expect_start_again() {
  grep -qiE "start the branch again from .*$2" <<<"$1" || fail "no 'start the branch again from $2' in: $1"
}

# expect_not_before_code: the gate exited 1 with one reason, a line that says the tests weren't locked before the
# code.
expect_not_before_code() {
  local reasons
  expect_status 1
  expect_line "GATE: NOT READY"
  reasons="$(grep -E '^- ' "$OUT")"
  [ "$(grep -c . <<<"$reasons")" = 1 ] && grep -qF "weren't locked before the code" <<<"$reasons" \
    || fail "expected the one reason that the tests weren't locked before the code, got: $reasons"
}

# rebase_pr <base>: <base> gets a new commit, and the PR's branch is rebased onto it. PR 9's head is the new
# commit, with a pass verdict of its own. The lock tag stays where it was.
rebase_pr() {
  local lock
  lock="$(fx_tag acceptance/5)"
  base_moves "$1"
  g rebase -q "origin/$1"
  g push -q -f origin "$BRANCH"
  fx_pr_open 5 9 "$1"
  [ "$(fx_tag acceptance/5)" = "$lock" ] || fail "setup: the lock tag moved"
  git -C "$WORK" merge-base --is-ancestor "$lock" "$HEAD_SHA" && fail "setup: the rebase didn't move the PR"
  return 0
}
