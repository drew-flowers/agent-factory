#!/usr/bin/env bash
# lock-tests.sh reads the check's results as the gate does (#83's verifier findings):
# - a fail line for something else that ends the file with no newline still refuses the lock;
# - a failing new test whose name has a quote, a backslash or a tab still locks, though git quotes such names.
source "$(dirname "$0")/../lib/factory.sh"
( source "$(dirname "$0")/../lib/factory.sh"
  fx_repo main on
  fx_check_script main '[ -z "${FACTORY_RESULTS:-}" ] || printf "pass README.md\nfail shellcheck" > "$FACTORY_RESULTS"'
  fx_issue_branch 5
  before="$(git -C "$WORK" rev-parse HEAD)"
  fx_write_test 5 'exit 1'
  fx_lock
  expect_status 1
  expect_output "fail shellcheck"
  [ "$(git -C "$WORK" rev-parse HEAD)" = "$before" ] || fail "lock-tests.sh made a commit"
) || { echo "with a last line that has no newline" >&2; exit 1; }
for name in 'a"b' 'a\b' "$(printf 'a\tb')"; do
  ( source "$(dirname "$0")/../lib/factory.sh"
    fx_repo main on
    # Every test under test/ fails, as new tests do before their work is done.
    fx_check_script main '[ -z "${FACTORY_RESULTS:-}" ] || (cd "$1" && find test -type f | sed "s/^/fail /") > "$FACTORY_RESULTS"'
    fx_issue_branch 5
    fx_write_test "5-$name" 'exit 1'
    fx_lock
    expect_status 0
    expect_output "locked: acceptance/5"
  ) || { echo "with the new test 5-$name.test.sh" >&2; exit 1; }
done
exit 0
