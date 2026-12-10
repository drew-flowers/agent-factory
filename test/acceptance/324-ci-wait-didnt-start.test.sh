#!/usr/bin/env bash
# #324: Given a PR whose earlier head had a CI run, when no run starts on the head within FACTORY_CI_START seconds,
# then ci-wait.sh exits 1 and says that CI didn't start.
# The earlier head is the commit before the head, or a head that a force push replaced. FACTORY_CI_START is 3,
# FACTORY_CI_POLL is 1 and FACTORY_CI_WAIT is 120, and the head never gets a run. It waits the 3 seconds first: it
# ends no sooner than 2 seconds after it starts. "Says that CI didn't start": a line of its output says "CI didn't
# start" or "CI did not start", in any case. It says no pass: no line says "CI passed".
source "$(dirname "$0")/../lib/factory.sh"
for earlier in parent gone; do
  ( source "$(dirname "$0")/../lib/factory.sh"
    source "$(dirname "$0")/324-lib.sh"
    ci_pr
    base_and_other_branch_ran
    if [ "$earlier" = parent ]; then sha="$(git -C "$ORIGIN" rev-parse "$HEAD_SHA^")"; else sha="$(gone_head 5)"; fi
    ran "$sha" "$BRANCH"
    run_ciwait 3
    expect_status 1
    [ "$TOOK" -ge 2 ] || fail "ci-wait.sh ended after $TOOK seconds, before FACTORY_CI_START"
    [ "$TOOK" -lt 60 ] || fail "ci-wait.sh waited $TOOK seconds, well past FACTORY_CI_START"
    grep -qiE "CI did(n't| not) start" "$OUT" || fail "the output doesn't say that CI didn't start"
    ! grep -qi "CI passed" "$OUT" || fail "the output says that CI passed"
  ) || { echo "with the earlier head: $earlier" >&2; exit 1; }
done
exit 0
