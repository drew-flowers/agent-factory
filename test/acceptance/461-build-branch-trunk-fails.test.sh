#!/usr/bin/env bash
# #461: Given that trunk.sh exits with a status other than 0, when build-branch.sh needs the trunk, then it prints
# nothing on standard output, prints trunk.sh's error on standard error, and exits 1.
# It needs the trunk with no argument, and with a whole number <M> when origin has no milestone-<M>. With a
# milestone-<M> on origin, or a name of a branch on origin, it doesn't need the trunk, and prints the branch.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/461-lib.sh"
bb_repo a/b
fx_set master BASE_BRANCH release

(cd "$WORK" && bash "$TRUNK_SH") > /dev/null 2> "$FX/trunk.err" && fail "trunk.sh exited 0 with no release branch"

run_bb
expect_fails 1 "no argument"
expect_stderr_has "$FX/trunk.err" "no argument"
run_bb 8
expect_fails 1 "the argument 8"
expect_stderr_has "$FX/trunk.err" "the argument 8"

run_bb 7
expect_prints milestone-7 "the argument 7"
run_bb a/b
expect_prints a/b "the argument a/b"
exit 0
