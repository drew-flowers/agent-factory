#!/usr/bin/env bash
# #461: Given an origin that git ls-remote can't reach, build-branch.sh prints git's error on standard error and
# exits 2. That holds with no argument, a whole number and a name.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/461-lib.sh"
bb_repo a/b
g remote set-url origin "$FX/nowhere.git"

(cd "$WORK" && git ls-remote --heads origin) > /dev/null 2> "$FX/git.err" && fail "git ls-remote reached nowhere.git"

for arg in "" 7 8 a/b no-such-branch; do
  if [ -z "$arg" ]; then run_bb; what="no argument"; else run_bb "$arg"; what="the argument $arg"; fi
  expect_fails 2 "$what"
  expect_stderr_has "$FX/git.err" "$what"
done
exit 0
