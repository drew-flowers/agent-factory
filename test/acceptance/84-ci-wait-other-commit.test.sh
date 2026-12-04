#!/usr/bin/env bash
# shellcheck disable=SC2034 # expect_status, from the sourced library, reads STATUS.
# #84: Given a failed run on a commit other than the head, then it exits 0.
# The failed run is on the PR's earlier commit and on the base branch's commit. The head's runs passed.
source "$(dirname "$0")/../lib/factory.sh"
fx_repo main on
fx_pr 5 9
earlier="$(git -C "$ORIGIN" rev-parse "$HEAD_SHA^")"
basesha="$(git -C "$ORIGIN" rev-parse refs/heads/main)"
for sha in "$earlier" "$basesha"; do
  fx_check_runs "$sha" '[{"name": "check", "status": "completed", "conclusion": "failure"}]'
done
fx_check_runs "$HEAD_SHA" '[{"name": "check", "status": "completed", "conclusion": "success"}]'
STATUS=0
(cd "$WORK" && FACTORY_CI_POLL=1 FACTORY_CI_WAIT=5 bash "$ROOT/skills/work-issue/tools/ci-wait.sh" 9) > "$OUT" 2>&1 \
  || STATUS=$?
expect_status 0
exit 0
