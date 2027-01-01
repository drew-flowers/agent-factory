#!/usr/bin/env bash
# Commit the issue's acceptance tests, push the issue branch, and comment "factory-lock: <commit>" on the issue.
# The factory-lock workflow then tags that commit acceptance/<N>, or acceptance/<N>.<k> for an amendment, which
# locks the tests for the rest of the issue. A comment, not a tag push, because cloud sessions can't push tags.
# Then wait FACTORY_LOCK_WAIT seconds (180 by default, 999999999 at most) for the tag: a refusal from the workflow
# stops with exit 1, and no answer only warns.
# Before it commits, it runs the check and refuses while anything fails but the new tests. FACTORY_ONLY_TESTS names
# the test files that the lock adds or changes, so a check that reads it runs no other test. Tests that are already in
# a commit get the same check before the first request for that commit's lock, and the refusal says how to undo it.
# A first lock must be one commit on top of the base, so it refuses when the branch already has a commit of its own.
# A first lock only adds tests: it refuses one that changes a file already in ACCEPTANCE_DIR at the base.
# On a rerun, it pushes a lock commit already on the branch only if that commit only adds tests.
# When it, or the workflow, says to start the branch again from the base, it prints the push that replaces the old
# branch on origin, with --force-with-lease. It never makes that push itself.
# With no tag yet, a rerun after code commits asks again for the lock of the branch's first commit, its lock commit.
# It sources lock-request.sh, which asks for a lock and waits for the tag, lock-check.sh, which runs the check before a
# lock, and first-lock.sh, which judges a first lock and says how to start the branch again.
# Run from the repo, on the issue-<N>-... branch.
#   lock-tests.sh                    lock the tests, or relock them after an amendment
#   lock-tests.sh --amend "<reason>" unlock tests that are wrong, so they can be fixed and relocked
set -eu
tools="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
. "$tools/config.sh"
. "$tools/issue-locks.sh"
. "$tools/acceptance-tests.sh"
. "$tools/whole-number.sh"
. "$tools/check-settings.sh"
. "$tools/issue-base.sh"
. "$tools/issue-branch.sh"
. "$tools/lock-request.sh"
. "$tools/lock-check.sh"
. "$tools/first-lock.sh"
: "${WAIT-}" "${base-}"
given="${FACTORY_LOCK_WAIT:-180}"
WAIT="$(whole_seconds "$given")" || { echo "FACTORY_LOCK_WAIT must be a whole number of seconds, not: $given" >&2; exit 1; }
cd "$(git rev-parse --show-toplevel)"
unset ACCEPTANCE_TESTS
eval "$(config_text .factory/config)"
branch="$(git branch --show-current)"
n="$(branch_issue "$branch")" || { echo "not on an issue-<N>-... branch: $branch" >&2; exit 1; }
lock="acceptance/$n"
lock_subject="Add acceptance tests for #$n"; amend_subject="Amend acceptance tests for #$n"
marker="$(git rev-parse --git-path "factory-amend-$n")"

remote="$(origin_tags)" || { echo "can't read origin's tags" >&2; exit 1; }
first_lock=""; amendments=""
read_issue_locks "$n" <<<"$(tag_names <<<"$remote")"
locked="$first_lock"
amends="$(grep -c . <<<"$amendments" || true)"

# clean_reason: print stdin without any Co-Authored-By: line. Fail if nothing but white space is left. A line that
# isn't valid UTF-8 is still text.
clean_reason() {
  local r
  r="$(grep -aviE '^[[:space:]]*Co-Authored-By:' || true)"
  [ -n "$(printf '%s' "$r" | tr -d '[:space:]')" ] \
    || { echo "the reason is empty once its Co-Authored-By: lines are left out: say what's wrong with the tests" >&2; return 1; }
  printf '%s\n' "$r"
}

# relock_after_code: an earlier run warned that no tag came, and code was committed since. If the branch's first
# commit after the base is its lock commit, "Add acceptance tests for #<N>", ask for that lock again, with a new
# comment even if an earlier run posted one, and exit. Push only if origin's copy of the branch lacks the lock
# commit. Exit 1, with nothing pushed or posted, if the lock commit changes a file outside ACCEPTANCE_DIR. Return
# if the branch has no lock commit.
relock_after_code() {
  local first
  fetch_base
  first="$(git rev-list --reverse HEAD --not "refs/remotes/origin/$base" | head -n 1)"
  [ -n "$first" ] && [ "$(git log -1 --format=%s "$first")" = "$lock_subject" ] || return 0
  only_tests "$first"
  check_commit "$first" undo_branch
  origin_holds "$first" || git push -q origin "$branch"
  echo "no tag $lock on origin, and $branch has commits after its lock commit: asking again for the lock of $first"
  ask_lock "$first" again "$lock"
}

if [ "${1:-}" = --amend ]; then
  reason="${2:?usage: lock-tests.sh --amend \"<reason the tests are wrong>\"}"
  [ -n "$locked" ] || { echo "not locked yet: just fix the tests" >&2; exit 1; }
  [ ! -e "$marker" ] || { echo "already unlocked: fix the tests, then run lock-tests.sh" >&2; exit 1; }
  [ "$amends" -lt "$MAX_AMENDMENTS" ] || { echo "already amended $amends times: go to step 7 of work-issue, which says when to escalate" >&2; exit 1; }
  reason="$(printf '%s\n' "$reason" | clean_reason)" || exit 1
  printf '%s\n' "$reason" > "$marker"
  echo "unlocked $ACCEPTANCE_DIR: fix the tests, then run lock-tests.sh to relock"
  exit 0
fi

[ -d "$ACCEPTANCE_DIR" ] || { echo "no tests: $ACCEPTANCE_DIR doesn't exist" >&2; exit 1; }
git add -- "$ACCEPTANCE_DIR"
if git diff --cached --quiet -- "$ACCEPTANCE_DIR"; then
  subject="$(git log -1 --format=%s)"
  head_tagged=""
  awk -v h="$(git rev-parse HEAD)" '$1 == h' <<<"$remote" | tag_names | lock_names "$n" | grep -q . && head_tagged=1
  if [ -z "$head_tagged" ] && [ "$subject" = "$amend_subject" ] && [ -n "$locked" ]; then
    check_commit "$(git rev-parse HEAD)" undo_head
    push_lock "$lock.$((amends + 1))" "$(git log -1 --format=%b)"
  elif [ -z "$head_tagged" ] && [ "$subject" = "$lock_subject" ] && [ -z "$locked" ]; then
    first_on_base HEAD^
    only_tests HEAD
    check_commit "$(git rev-parse HEAD)" undo_head
    push_lock "$lock"
  fi
  [ -n "$locked" ] || relock_after_code
  echo "no changes to the tests in $ACCEPTANCE_DIR" >&2
  [ -n "$locked" ] || first_on_base HEAD
  exit 1
fi

if [ -e "$marker" ]; then
  reason="$(clean_reason < "$marker")" || exit 1
  check_tests undo_nothing --cached
  git commit -q -m "$amend_subject" -m "$reason" -- "$ACCEPTANCE_DIR"
  push_lock "$lock.$((amends + 1))" "$reason"
fi

[ -z "$locked" ] || { echo "already locked: $lock. If the tests are wrong, use --amend" >&2; exit 1; }
first_on_base HEAD
find_changed_earlier_tests --cached HEAD
if [ -n "$changed_earlier_tests" ]; then
  git reset -q -- "$ACCEPTANCE_DIR"
  refuse_changed_earlier_tests "the tests to lock change files that are in $ACCEPTANCE_DIR at $base:" \
    " Then run lock-tests.sh again."
  exit 1
fi
check_tests undo_nothing --cached
git commit -q -m "$lock_subject" -- "$ACCEPTANCE_DIR"
push_lock "$lock"
