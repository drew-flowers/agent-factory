#!/usr/bin/env bash
# #26: A failing check fails the job. No step that runs the check, and no job that has such a step, has
# continue-on-error, and the workflow has no `|| true`.
source "$(dirname "$0")/../lib/factory.sh"
ci_workflow_json
jq -e "$CI_JQ"'
  [.jobs[]? | select(type == "object" and any((.steps // [])[]; type == "object" and runs_check))] as $jobs
  | ($jobs | length > 0)
    and all($jobs[]; (has("continue-on-error") | not)
                     and all(.steps[] | select(type == "object" and runs_check); has("continue-on-error") | not))' \
  "$FX/workflow.json" >/dev/null || fail "no step runs the check, or it or its job has continue-on-error"
grep -nE '\|\|[[:space:]]*true' "$WORKFLOW" > "$OUT" && fail "the workflow has || true"
exit 0
