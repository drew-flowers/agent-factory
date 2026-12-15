#!/usr/bin/env bash
# #461: Given no argument, when build-branch.sh runs in a clone, then it prints the trunk's name, as trunk.sh prints
# it, and exits 0. Given a whole number <M> and no branch milestone-<M> on origin, it prints the trunk's name and
# exits 0. Given a whole number <M> and a branch milestone-<M> on origin, it prints milestone-<M> and exits 0.
# A whole number is a run of the digits 0 to 9. Its leading zeros don't count: 007 is milestone 7.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/461-lib.sh"
bb_repo milestone-0 milestone-123456789012345678901234567890
fx_save repo

trunk="$(trunk_now)" || fail "trunk.sh failed on the fixture"
[ "$trunk" = develop ] || fail "the fixture's trunk is $trunk, not develop"

run_bb
expect_prints "$trunk" "no argument"

# The argument, and the branch that build-branch.sh prints. TRUNK stands for the trunk's name.
while IFS='|' read -r arg want; do
  [ "$want" = TRUNK ] && want="$trunk"
  run_bb "$arg"
  expect_prints "$want" "the argument $arg"
done <<'CASES'
7|milestone-7
007|milestone-7
0|milestone-0
000|milestone-0
123456789012345678901234567890|milestone-123456789012345678901234567890
8|TRUNK
70|TRUNK
08|TRUNK
99999999999999999999999999999999999999|TRUNK
CASES

# The trunk is the default branch when BASE_BRANCH isn't set: it's still the name that trunk.sh prints.
fx_restore repo
fx_on master
grep -v '^BASE_BRANCH=' "$WORK/.factory/config" > "$FX/config" || fail "remove BASE_BRANCH"
cp "$FX/config" "$WORK/.factory/config" || fail "remove BASE_BRANCH"
fx_commit master "Unset BASE_BRANCH"
trunk="$(trunk_now)" || fail "trunk.sh failed with no BASE_BRANCH"
[ "$trunk" = master ] || fail "with no BASE_BRANCH, the fixture's trunk is $trunk, not master"
run_bb
expect_prints master "no argument, no BASE_BRANCH"
run_bb 8
expect_prints master "the argument 8, no BASE_BRANCH"
exit 0
