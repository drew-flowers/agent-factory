#!/usr/bin/env bash
# #33: Given a checkout with no .factory/config, or not on an issue-<N>-... branch, when the Write tool targets
# a file in ACCEPTANCE_DIR, then the hook exits 0.
# Each case also tries a Bash redirect, which the hook would block if it judged the checkout as locked, so the
# test fails if the rule that lets the checkout through is deleted. Each case has the lock tag acceptance/5.
source "$(dirname "$0")/../lib/factory.sh"
fx_repo main on

try() {
  fx_hook Write "$WORK/test/acceptance/5.test.sh"
  [ "$STATUS" = 0 ] || fail "$1: Write: expected exit 0, got $STATUS"
  fx_hook Bash "echo 'exit 0' > test/acceptance/5.test.sh"
  [ "$STATUS" = 0 ] || fail "$1: Bash redirect: expected exit 0, got $STATUS"
}

# Not on an issue branch.
g fetch -q origin
g switch -q -c change-for-5 origin/main
fx_write_test 5 'exit 0'
fx_commit_here "Add acceptance tests for #5"
g tag -a acceptance/5 -m acceptance/5
try "branch change-for-5"
g switch -q --detach
try "detached HEAD"

# On the issue branch, with no .factory/config.
g switch -q -c issue-5-change
g rm -q .factory/config
fx_commit_here "Remove the factory config"
[ ! -e "$WORK/.factory/config" ] || fail "setup: .factory/config still exists"
try "no .factory/config"
exit 0
