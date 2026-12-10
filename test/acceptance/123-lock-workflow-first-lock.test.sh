#!/usr/bin/env bash
# #123: Given a `factory-lock:` comment for a first lock, when the lock workflow's script runs, then it makes the
# tag acceptance/<N> if the lock is on the base, and otherwise makes no tag and replies with a comment that starts
# "factory-lock refused:". An amendment gets its tag wherever its commit is.
# - On the base: the plain case; a base with later commits that the issue branch lacks; an issue with a milestone,
#   whose branch has a commit that the trunk lacks before the issue branch starts, and a later one; a trunk that
#   BASE_BRANCH names, which has commits that the default branch lacks; and an ACCEPTANCE_DIR that the config sets
#   to another folder. The plain case's lock after a code commit is refused.
# - After code: the lock's commit changes only tests, so only its place refuses it, and the reply tells the
#   builder to start the branch again from the base. The cases: one code commit before the tests, two code
#   commits, and two for an issue with a milestone. In the first of those, the branch starts on the milestone's
#   branch. In the second, it starts on a commit of the trunk that the milestone's branch lacks, so that commit is
#   on the issue branch and not on the base.
# - Other files: the commit is one commit on top of the base, so only its files refuse it. With the tests, it adds
#   a code file, adds a folder or a file whose name starts as ACCEPTANCE_DIR's does, deletes a file, moves a file
#   into ACCEPTANCE_DIR, or changes a file's mode. Or it holds only a code file. In the last case, the config names
#   another folder as ACCEPTANCE_DIR, so test/acceptance is outside it.
# - Amendments after code: the first lock is on the base. Each of the two amendments comes after a new code
#   commit, and gets its tag. With the issue's tags gone from origin, the last commit is a first lock, and the
#   script refuses it.
# - A clone that holds only the newest commit of the default branch, as a GitHub Actions checkout starts: the lock
#   is on the default branch's newest commit; on an older commit of it; or the issue has a milestone, so the clone
#   holds no commit of the base. In that clone, the script still refuses a first lock that comes after a code
#   commit.
# Each case starts from the saved fixture "repo", a repo with AUTO_MERGE on, or "moved", that repo after main gets
# a new commit. The trunk that BASE_BRANCH names needs a repo of its own.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/123-lib.sh"

# newest_commit_run: run the lock workflow's script as fx_lock_workflow does, but in a clone of origin that holds
# only the newest commit of the default branch.
# shellcheck disable=SC2034
newest_commit_run() {
  python3 "$ROOT/test/lib/yamlsub.py" "$LOCK_WORKFLOW" > "$FX/lock-workflow.json" || fail "can't read $LOCK_WORKFLOW"
  jq -r '[.jobs[].steps[] | (.run // "") | select(test("GITHUB_EVENT_PATH"))] | .[0]' "$FX/lock-workflow.json" \
    > "$FX/lock-step.sh" || fail "can't read the workflow's script"
  RUNNER="$FX/runner"
  git clone -q --depth 1 "file://$(cd "$ORIGIN" && { pwd -W 2>/dev/null || pwd; })" "$RUNNER" 2>/dev/null \
    || fail "git clone --depth 1"
  [ "$(git -C "$RUNNER" rev-list --count --all)" = 1 ] || fail "setup: the clone holds more than one commit"
  [ "$(git -C "$RUNNER" rev-parse HEAD)" = "$(git -C "$ORIGIN" rev-parse HEAD)" ] \
    || fail "setup: the clone's commit isn't the default branch's newest"
  STATUS=0
  (cd "$RUNNER" && GITHUB_EVENT_PATH="$FX/event.json" GITHUB_REPOSITORY=o/r GH_TOKEN=fake bash "$FX/lock-step.sh") \
    > "$OUT" 2>&1 || STATUS=$?
}

# on_base <case>: from the fixture "repo", make the first lock of an on-base case, run the script, and expect
# the tag. The case after-code expects a refusal.
on_base() {
  fx_restore repo
  case "$1" in
    plain) fx_issue_branch 5; tests_commit ;;
    base-moved) fx_issue_branch 5; tests_commit; base_moves main; base_moves main ;;
    milestone)
      fx_branch milestone-2; base_moves milestone-2
      fx_issue_branch 5 milestone-2; in_milestone 2; tests_commit; base_moves milestone-2 ;;
    other-dir)
      fx_set main ACCEPTANCE_DIR spec/locked
      fx_issue_branch 5
      mkdir -p "$WORK/spec/locked/deep"; echo 'exit 0' > "$WORK/spec/locked/deep/5.test.sh"
      fx_commit_here "Add acceptance tests for #5" ;;
    after-code) fx_issue_branch 5; code_commit a; tests_commit ;;
  esac
  ask_lock
  if [ "$1" = after-code ]; then expect_refused; else expect_locked acceptance/5; fi
}

# after_code <case> <base>: from the fixture "repo", with a branch milestone-2, make a first lock after code, run
# the script, and expect a refusal that says to start again from <base>.
after_code() {
  fx_restore repo
  fx_branch milestone-2
  case "$1" in
    one) fx_issue_branch 5; code_commit a ;;
    two) fx_issue_branch 5; code_commit a; code_commit b ;;
    milestone) fx_issue_branch 5 milestone-2; in_milestone 2; code_commit a ;;
    trunk-commit) base_moves main; fx_issue_branch 5 main; in_milestone 2 ;;
  esac
  tests_commit
  ask_lock
  expect_refused
  expect_start_again "$REFUSAL" "$2"
}

# other_files <case>: from the fixture "repo", make a first lock on the base whose commit changes a file outside
# ACCEPTANCE_DIR, run the script, and expect a refusal.
other_files() {
  fx_restore repo
  [ "$1" != other-dir ] || fx_set main ACCEPTANCE_DIR spec/locked
  fx_issue_branch 5
  fx_write_test 5 'exit 0'
  case "$1" in
    with-code) echo code > "$WORK/code.txt" ;;
    only-code) rm -rf "$WORK/test"; echo code > "$WORK/code.txt" ;;
    sibling-dir) mkdir -p "$WORK/test/acceptance-more"; echo 'exit 0' > "$WORK/test/acceptance-more/5.test.sh" ;;
    sibling-file) echo notes > "$WORK/test/acceptance.txt" ;;
    deletes) g rm -q README.md ;;
    renames) g mv README.md test/acceptance/README.md ;;
    mode) chmod +x "$WORK/README.md" ;;
    other-dir) ;;
  esac
  fx_commit_here "Add acceptance tests for #5"
  ask_lock
  expect_refused
}

# newest_commit <case>: from the fixture "moved", make a first lock, run the script in a clone that holds only
# the newest commit of the default branch, and expect the tag. The case after-code expects a refusal.
newest_commit() {
  fx_restore moved
  case "$1" in
    newest) fx_issue_branch 5; tests_commit ;;
    older) fx_issue_branch 5; tests_commit; base_moves main; base_moves main ;;
    milestone)
      fx_branch milestone-2; base_moves milestone-2
      fx_issue_branch 5 milestone-2; in_milestone 2; tests_commit; base_moves milestone-2; base_moves main ;;
    after-code) fx_issue_branch 5; code_commit a; tests_commit ;;
  esac
  RUN_LOCK=newest_commit_run ask_lock
  if [ "$1" = after-code ]; then expect_refused; else expect_locked acceptance/5; fi
}

( source "$(dirname "$0")/../lib/factory.sh"
  fx_develop_repo
  fx_issue_branch 5 develop
  tests_commit
  ask_lock
  expect_locked acceptance/5
) || { echo "case: on the base, trunk-setting" >&2; exit 1; }

fx_repo main on
fx_save repo
base_moves main
fx_save moved

for c in plain base-moved milestone other-dir after-code; do
  ( on_base "$c" ) || { echo "case: on the base, $c" >&2; exit 1; }
done
for c in one:main two:main milestone:milestone-2 trunk-commit:milestone-2; do
  ( after_code "${c%%:*}" "${c#*:}" ) || { echo "case: after code, ${c%%:*}" >&2; exit 1; }
done
for c in with-code only-code sibling-dir sibling-file deletes renames mode other-dir; do
  ( other_files "$c" ) || { echo "case: other files, $c" >&2; exit 1; }
done
for c in newest older milestone after-code; do
  ( newest_commit "$c" ) || { echo "case: newest commit clone, $c" >&2; exit 1; }
done

( fx_restore repo
  fx_issue_branch 5
  tests_commit
  ask_lock
  expect_locked acceptance/5
  first="$SHA"
  for k in 1 2; do
    code_commit "code-$k"
    tests_commit "amendment $k" Amend
    ask_lock
    expect_locked "acceptance/5.$k"
  done
  [ "$(fx_tag acceptance/5)" = "$first" ] || fail "acceptance/5 moved"
  for t in acceptance/5 acceptance/5.1 acceptance/5.2; do
    git -C "$ORIGIN" tag -d "$t" >/dev/null || fail "setup: $t"
  done
  ask_lock
  expect_refused
) || { echo "case: amendments after code" >&2; exit 1; }
exit 0
