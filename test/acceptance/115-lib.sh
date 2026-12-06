# Helpers for #115's tests of the test-lock hook. Source this after test/lib/factory.sh.
# shellcheck shell=bash

# fx115_locked: the clone on branch issue-97-change, with the tests test/acceptance/97-a.test.sh and
# test/acceptance/97-b.test.sh committed, the lock tag acceptance/97, and a file a.sh at the root.
fx115_locked() {
  fx_repo main on
  fx_issue_branch 97
  mkdir -p "$WORK/test/acceptance"
  printf '#!/usr/bin/env bash\nexit 0\n' > "$WORK/test/acceptance/97-a.test.sh"
  printf '#!/usr/bin/env bash\nexit 0\n' > "$WORK/test/acceptance/97-b.test.sh"
  echo 'echo a' > "$WORK/a.sh"
  fx_commit_here "Add acceptance tests for #97"
  g tag -a acceptance/97 -m acceptance/97
}

# fx115_expect <status> <command>: the hook, judging the Bash command <command>, exits <status>.
fx115_expect() {
  fx_hook Bash "$2"
  [ "$STATUS" = "$1" ] || fail "Bash command, expected exit $1, got $STATUS:
$2"
}
