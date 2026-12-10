#!/usr/bin/env bash
# shellcheck disable=SC2034 # expect_status, from the sourced library, reads STATUS.
# #324: Given a PR none of whose heads had a CI run, when no run starts within FACTORY_CI_START seconds, then
# ci-wait.sh exits 0 and says that no CI ran.
# The repo has an active workflow. Commits that aren't heads of the PR had runs: the base branch's commit, and the
# head of another branch. FACTORY_CI_START is 3, FACTORY_CI_POLL is 1 and FACTORY_CI_WAIT is 120. It waits the 3
# seconds first: it ends no sooner than 2 seconds after it starts. "Says that no CI ran": a line of its output
# contains "no CI ran", in any case.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/324-lib.sh"
ci_pr
base_and_other_branch_ran
run_ciwait 3
expect_status 0
[ "$TOOK" -ge 2 ] || fail "ci-wait.sh ended after $TOOK seconds, before FACTORY_CI_START"
[ "$TOOK" -lt 60 ] || fail "ci-wait.sh waited $TOOK seconds, well past FACTORY_CI_START"
grep -qi "no CI ran" "$OUT" || fail "the output doesn't say that no CI ran"
exit 0
