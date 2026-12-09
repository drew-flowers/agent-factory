#!/usr/bin/env bash
# #83: Given new tests, when lock-tests.sh runs, then it first runs the checkout's .factory/check.sh on the
# checkout, with FACTORY_RESULTS set.
# Given a check whose results hold fail lines only for new tests, then lock-tests.sh locks as before.
# "On the checkout": the check's argument is the clone's root. "First": the check ran before the lock commit, so
# the commit and the comment came after it. "Locks as before": exit 0, the tests committed, and a factory-lock
# comment on the issue. Two cases: the new tests fail, and one new test passes while another fails.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/83-fake-check.sh"
for second in 'exit 1' 'exit 0'; do
  ( source "$(dirname "$0")/../lib/factory.sh"
    source "$(dirname "$0")/83-fake-check.sh"
    fx_repo main on
    fake_check tests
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
exit 0
