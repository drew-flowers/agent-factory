#!/usr/bin/env bash
# #156: Given a branch with the lock commit, then a code commit, and no lock tag of issue N on origin, when
# `lock-tests.sh <N>` runs, then it posts `factory-lock: <the lock commit>` on issue N. It makes no new commit, and
# no branch on origin changes.
# The lock workflow gives no answer, as in the case that got the issue stuck. The cases are in 156-lib.sh. In
# "asked", an earlier run's comment for the lock commit is already there, so this run's ask is a second one. Each
# case runs lock-tests.sh once, with FACTORY_LOCK_WAIT=0 so that it doesn't wait for the tag that never comes, and
# checks both the comments and origin's branches.
# Given a branch whose first commit after the base changes a file outside `ACCEPTANCE_DIR`, and no lock tag, when
# `lock-tests.sh <N>` runs, then it posts no `factory-lock:` comment and exits 1. The first commit: a code commit
# before a lock commit; a commit with the lock commit's subject that adds the test and code, or deletes a file,
# before a code commit; that commit alone; code commits and no test at all; or a code commit before a lock commit
# for an issue in a milestone. The branch is on origin, and nothing is staged.
# Given a branch with the lock commit and a code commit, and `acceptance/<N>` on origin, when `lock-tests.sh <N>`
# runs, then it posts no `factory-lock:` comment. The tag is at the lock commit: lightweight, annotated as by hand,
# only on origin so the clone hasn't fetched it, fetched into the clone too, or with an amendment acceptance/5.1 as
# well. Or it's at another commit.
# Each case starts from one of three saved fixtures that setup_case in 144-lib.sh makes, "plain", "other-dir" and
# "milestone", or from "one", the branch that after_code one makes.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/123-lib.sh"
source "$(dirname "$0")/144-lib.sh"
source "$(dirname "$0")/156-lib.sh"

fx_save empty
for f in plain other-dir milestone; do
  fx_restore empty
  unset BRANCH
  setup_case "$f"
  fx_save "$f"
done

# setup_case <case>: from here on, restore the fixture that the setup_case of 144-lib.sh made above for the case,
# and set BASE and BRANCH as it does. after_code calls it.
setup_case() {
  case "$1" in
    other-dir | milestone) fx_restore "$1" ;;
    *) fx_restore plain ;;
  esac
  BRANCH=issue-5-change
  if [ "$1" = milestone ]; then BASE=milestone-2; else BASE=main; fi
}

# relock <case>: lock-tests.sh asks again for the lock commit, and changes no branch on origin.
relock() {
  after_code "$1"
  before="$(lock_asks "$LOCK")"
  branches="$(git -C "$ORIGIN" for-each-ref --format='%(objectname) %(refname)' refs/heads)"
  FACTORY_LOCK_WAIT=0 fx_lock 5
  [ "$(lock_asks "$LOCK")" = $((before + 1)) ] \
    || fail "no new comment 'factory-lock: $LOCK' on issue 5: $(fx_comments 5)"
  [ "$(lock_asks "$HEAD_SHA")" = 0 ] || fail "it asked to lock the code commit $HEAD_SHA"
  [ "$(git -C "$WORK" rev-parse HEAD)" = "$HEAD_SHA" ] || fail "the branch's head moved from $HEAD_SHA"
  git -C "$WORK" diff --cached --quiet || fail "it left changes staged"
  after="$(git -C "$ORIGIN" for-each-ref --format='%(objectname) %(refname)' refs/heads)"
  [ "$after" = "$branches" ] || fail "origin's branches changed from: $branches to: $after"
}

# first_not_tests <case> [setup case]: lock-tests.sh posts no factory-lock: comment, and exits 1.
first_not_tests() {
  setup_case "${2:-plain}"
  case "$1" in
    code-first) code_commit a; fx_write_test 5 'exit 0'; lock_commit; code_commit b ;;
    mixed) fx_write_test 5 'exit 0'; echo code > "$WORK/code.txt"; lock_commit; code_commit b ;;
    mixed-alone) fx_write_test 5 'exit 0'; echo code > "$WORK/code.txt"; lock_commit ;;
    deletes) fx_write_test 5 'exit 0'; g rm -q README.md; lock_commit; code_commit b ;;
    no-test) code_commit a; code_commit b ;;
    milestone) code_commit a; fx_write_test 5 'exit 0'; lock_commit; code_commit b ;;
  esac
  g push -q origin "$BRANCH"
  first="$(git -C "$WORK" rev-list --reverse HEAD --not "origin/$BASE" | head -n 1)"
  [ -n "$(git -C "$WORK" diff --name-only "$first^" "$first" -- . ':(exclude)test/acceptance')" ] \
    || fail "setup: the first commit changes nothing outside test/acceptance"
  git -C "$WORK" diff --cached --quiet || fail "setup: something is staged"
  FACTORY_LOCK_WAIT=1 fx_lock 5
  expect_status 1
  [ -z "$(lock_comments)" ] || fail "a factory-lock: comment appeared: $(lock_comments)"
}

# tag_exists <case>: from the fixture "one", with the case's lock tag on origin, lock-tests.sh posts no
# factory-lock: comment.
tag_exists() {
  fx_restore one
  case "$1" in
    plain) git -C "$ORIGIN" tag acceptance/5 "$LOCK" ;;
    annotated) git -C "$ORIGIN" tag -a -m "by hand" acceptance/5 "$LOCK" ;;
    fetched) g tag acceptance/5 "$LOCK"; g push -q origin refs/tags/acceptance/5 ;;
    amended) git -C "$ORIGIN" tag acceptance/5 "$LOCK"; git -C "$ORIGIN" tag acceptance/5.1 "$HEAD_SHA" ;;
    elsewhere) git -C "$ORIGIN" tag acceptance/5 "$HEAD_SHA" ;;
  esac
  FACTORY_LOCK_WAIT=1 fx_lock 5
  [ -z "$(lock_comments)" ] || fail "a factory-lock: comment appeared: $(lock_comments)"
}

for c in code-first mixed mixed-alone deletes no-test; do
  ( first_not_tests "$c" ) || { echo "case: first commit not tests, $c" >&2; exit 1; }
done
( first_not_tests milestone milestone ) || { echo "case: first commit not tests, milestone" >&2; exit 1; }
for c in $AFTER_CODE_CASES; do
  ( relock "$c" ) || { echo "case: relock after code, $c" >&2; exit 1; }
done

after_code one
fx_save one
for c in plain annotated fetched amended elsewhere; do
  ( tag_exists "$c" ) || { echo "case: tag exists, $c" >&2; exit 1; }
done
exit 0
