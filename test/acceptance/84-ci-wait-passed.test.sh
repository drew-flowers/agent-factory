#!/usr/bin/env bash
# shellcheck disable=SC2034 # expect_status, from the sourced library, reads STATUS.
# #84: Given check runs on the PR's head that all ended success, neutral or skipped, or no check runs, when
# ci-wait.sh runs, then it exits 0 without waiting.
# "Without waiting": it finishes in less time than one look takes, with FACTORY_CI_POLL at 30 seconds.
source "$(dirname "$0")/../lib/factory.sh"
for runs in '[{"name": "a", "status": "completed", "conclusion": "success"},
              {"name": "b", "status": "completed", "conclusion": "neutral"},
              {"name": "c", "status": "completed", "conclusion": "skipped"}]' '[]' none; do
  ( source "$(dirname "$0")/../lib/factory.sh"
    fx_repo main on
    fx_pr 5 9
    [ "$runs" = none ] || fx_check_runs "$HEAD_SHA" "$runs"
    start=$SECONDS
    STATUS=0; (cd "$WORK" && FACTORY_CI_POLL=30 bash "$ROOT/skills/work-issue/tools/ci-wait.sh" 9) > "$OUT" 2>&1 || STATUS=$?
    expect_status 0
    [ $((SECONDS - start)) -lt 15 ] || fail "ci-wait.sh waited $((SECONDS - start)) seconds"
  ) || { echo "with the runs: $runs" >&2; exit 1; }
done
exit 0
