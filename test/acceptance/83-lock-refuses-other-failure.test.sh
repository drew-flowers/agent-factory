#!/usr/bin/env bash
# #83: Given a check whose results hold a fail line for anything else, such as another test file or
# "fail shellcheck", then lock-tests.sh exits 1 and prints that line. It makes no commit, posts no comment and
# pushes nothing.
# Given a check that writes no results, or an empty file, then lock-tests.sh exits 1 with a line that contains
# "the check reported no test results". It makes no commit, posts no comment and pushes nothing.
# The new test fails in every case, as a new test does before its work is done. "Pushes nothing": origin has no
# issue branch afterwards.
source "$(dirname "$0")/../lib/factory.sh"
case_of() {
  ( source "$(dirname "$0")/../lib/factory.sh"
    source "$(dirname "$0")/83-fake-check.sh"
    fx_repo main on
    case "$1" in
      other-test)
        fake_check tests
        fx_on main; mkdir -p "$WORK/test/old"
        printf '#!/usr/bin/env bash\nexit 1\n' > "$WORK/test/old/broken.test.sh"
        fx_commit main "Add a broken test"
        want="fail test/old/broken.test.sh" ;;
      shellcheck)
        fake_check tests
        fx_on main; echo x > "$WORK/LINT_FAIL"; fx_commit main "Break the lint"
        want="fail shellcheck" ;;
      no-results) fake_check none; want="the check reported no test results" ;;
      empty-results) fake_check empty; want="the check reported no test results" ;;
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
for c in other-test shellcheck no-results empty-results; do case_of "$c"; done
exit 0
