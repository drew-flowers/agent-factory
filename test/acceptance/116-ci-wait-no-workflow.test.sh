#!/usr/bin/env bash
# shellcheck disable=SC2034 # expect_status, from the sourced library, reads STATUS.
# #116: Given a repo with no active workflow and a head with no runs, when ci-wait.sh runs, then it exits 0 at its
# first poll.
# "No active workflow": no workflows at all, or only disabled ones, in each of GitHub's disabled states.
# FACTORY_CI_POLL is 30, so a second poll would take 30 seconds. "At its first poll": it polled once, and ended in
# less than 15 seconds.
source "$(dirname "$0")/../lib/factory.sh"
for wf in '[]' '["disabled_manually"]' '["disabled_inactivity", "disabled_fork"]'; do
  ( source "$(dirname "$0")/../lib/factory.sh"
    source "$(dirname "$0")/116-lib.sh"
    ci_repo
    workflows "$wf"
    start=$SECONDS
    STATUS=0
    (cd "$WORK" && FACTORY_CI_POLL=30 FACTORY_CI_WAIT=120 bash "$CIWAIT" 9) > "$OUT" 2>&1 || STATUS=$?
    expect_status 0
    [ $((SECONDS - start)) -lt 15 ] || fail "ci-wait.sh waited $((SECONDS - start)) seconds"
    [ "$(polls)" = 1 ] || fail "ci-wait.sh polled $(polls) times"
  ) || { echo "with the workflows: $wf" >&2; exit 1; }
done
exit 0
