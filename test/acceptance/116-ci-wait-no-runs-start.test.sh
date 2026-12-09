#!/usr/bin/env bash
# shellcheck disable=SC2034 # expect_status, from the sourced library, reads STATUS.
# #116: Given a repo with CI and a head that gets no runs within FACTORY_CI_START seconds, when ci-wait.sh runs,
# then it exits 0, and its output says that no CI ran.
# The repo has one active workflow beside disabled ones, and the head never gets a run. FACTORY_CI_START is 4,
# FACTORY_CI_POLL is 1 and FACTORY_CI_WAIT is 120. It waits the 4 seconds first: it ends no sooner than 3 seconds
# after it starts, having polled more than once. "Says that no CI ran": a line of its output contains "no CI ran",
# in any case.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/116-lib.sh"
ci_repo
workflows '["disabled_inactivity", "active", "disabled_fork"]'
start=$SECONDS
STATUS=0
(cd "$WORK" && FACTORY_CI_POLL=1 FACTORY_CI_WAIT=120 FACTORY_CI_START=4 bash "$CIWAIT" 9) > "$OUT" 2>&1 \
  || STATUS=$?
took=$((SECONDS - start))
expect_status 0
[ "$took" -ge 3 ] || fail "ci-wait.sh ended after $took seconds, before FACTORY_CI_START"
[ "$(polls)" -gt 1 ] || fail "ci-wait.sh polled only $(polls) times"
[ "$took" -lt 60 ] || fail "ci-wait.sh waited $took seconds, well past FACTORY_CI_START"
grep -qi "no CI ran" "$OUT" || fail "the output doesn't say that no CI ran"
exit 0
