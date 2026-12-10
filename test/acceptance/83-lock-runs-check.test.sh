#!/usr/bin/env bash
# #83: Given new tests, when lock-tests.sh runs, then it first runs the checkout's .factory/check.sh on the
# checkout, with FACTORY_RESULTS set.
# Given a check whose results hold fail lines only for new tests, then lock-tests.sh locks as before.
# "On the checkout": the check's argument is the clone's root. "First": the check ran before the lock commit, so
# the commit and the comment came after it. "Locks as before": exit 0, the tests committed, and a factory-lock
# comment on the issue. Two cases: the new tests fail, and one new test passes while another fails.
# #83: Given a check whose results hold a fail line for anything else, such as another test file or
# "fail shellcheck", then lock-tests.sh exits 1 and prints that line. It makes no commit, posts no comment and
# pushes nothing.
# Given a check that writes no results, or an empty file, then lock-tests.sh exits 1 with a line that contains
# "the check reported no test results". It makes no commit, posts no comment and pushes nothing.
# The new test fails in every case, as a new test does before its work is done. "Pushes nothing": origin has no
# issue branch afterwards.
# #83: Given a relock after --amend, then the same rules hold.
# The tests are locked, then unlocked with --amend and changed. With "fail shellcheck" in the results, the relock
# exits 1, prints that line, and makes no commit, no comment and no push. With the lint fixed, the relock
# succeeds and asks for acceptance/5.1, while the changed new test still fails.
# The cases start from one saved repo, with the fake check in tests mode on main, or with no fake check yet.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/83-fake-check.sh"
fx_repo main on
fx_save plain
fake_check tests
fx_save tests

for second in 'exit 1' 'exit 0'; do
  ( fx_restore tests
    fx_issue_branch 5
    before="$(git -C "$WORK" rev-parse HEAD)"
    fx_write_test 5 'exit 1'
    printf '#!/usr/bin/env bash\n%s\n' "$second" > "$WORK/test/acceptance/5-more.test.sh"
    fx_lock
    expect_status 0
    [ "$(check_runs_count)" -ge 1 ] || fail "lock-tests.sh didn't run the check"
    IFS='|' read -r _ arg results < "$FX/check-ran"
    [ "$arg" = "$(cd "$WORK" && pwd -P)" ] || fail "the check ran on '$arg', not the clone's root"
    [ -n "$results" ] || fail "the check ran without FACTORY_RESULTS"
    sha="$(git -C "$WORK" rev-parse HEAD)"
    [ "$sha" != "$before" ] || fail "lock-tests.sh made no commit"
    git -C "$WORK" cat-file -e "$sha:test/acceptance/5.test.sh" 2>/dev/null || fail "HEAD doesn't hold the tests"
    fx_comments 5 | jq -r . | grep -qxF "factory-lock: $sha" || fail "no factory-lock comment for $sha on issue 5"
  ) || { echo "with the second new test: $second" >&2; exit 1; }
done

# refuses <case>: set up the check for <case>, then lock a new test that fails, and see that the check refuses it.
refuses() {
  ( case "$1" in
      other-test)
        fx_restore tests
        fx_on main; mkdir -p "$WORK/test/old"
        printf '#!/usr/bin/env bash\nexit 1\n' > "$WORK/test/old/broken.test.sh"
        fx_commit main "Add a broken test"
        want="fail test/old/broken.test.sh" ;;
      shellcheck)
        fx_restore tests
        fx_on main; echo x > "$WORK/LINT_FAIL"; fx_commit main "Break the lint"
        want="fail shellcheck" ;;
      no-results) fx_restore plain; fake_check none; want="the check reported no test results" ;;
      empty-results) fx_restore plain; fake_check empty; want="the check reported no test results" ;;
    esac
    fx_issue_branch 5
    before="$(git -C "$WORK" rev-parse HEAD)"; posts="$(comment_posts)"
    fx_write_test 5 'exit 1'
    fx_lock
    expect_status 1
    expect_output "$want"
    [ "$(check_runs_count)" -ge 1 ] || fail "lock-tests.sh didn't run the check"
    [ "$(git -C "$WORK" rev-parse HEAD)" = "$before" ] || fail "lock-tests.sh made a commit"
    [ "$(comment_posts)" = "$posts" ] || fail "lock-tests.sh posted a comment"
    [ -z "$(git -C "$ORIGIN" rev-parse -q --verify "refs/heads/$BRANCH")" ] || fail "lock-tests.sh pushed $BRANCH"
  ) || { echo "in the case $1" >&2; exit 1; }
}
for c in other-test shellcheck no-results empty-results; do refuses "$c"; done

( fx_restore tests
  fx_issue_branch 5
  fx_write_test 5 'exit 1'
  fx_lock
  expect_status 0
  fx_lock --amend "the test checks the wrong thing"
  expect_status 0
  fx_write_test 5 'echo changed; exit 1'
  echo x > "$WORK/LINT_FAIL"
  before="$(git -C "$WORK" rev-parse HEAD)"; posts="$(comment_posts)"
  pushed="$(git -C "$ORIGIN" rev-parse "refs/heads/$BRANCH")"
  runs="$(check_runs_count)"
  fx_lock
  expect_status 1
  expect_output "fail shellcheck"
  [ "$(check_runs_count)" -gt "$runs" ] || fail "the relock didn't run the check"
  [ "$(git -C "$WORK" rev-parse HEAD)" = "$before" ] || fail "the refused relock made a commit"
  [ "$(comment_posts)" = "$posts" ] || fail "the refused relock posted a comment"
  [ "$(git -C "$ORIGIN" rev-parse "refs/heads/$BRANCH")" = "$pushed" ] || fail "the refused relock pushed"
  rm "$WORK/LINT_FAIL"
  fx_lock
  expect_status 0
  expect_output "acceptance/5.1"
  [ "$(git -C "$WORK" rev-parse HEAD)" != "$before" ] || fail "the relock made no commit"
) || { echo "in the case: a relock after --amend" >&2; exit 1; }
exit 0
