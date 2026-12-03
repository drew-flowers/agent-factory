#!/usr/bin/env bash
# #58: Given the workflow template in skills/shape/templates/, it runs when a PR closes, from the base branch's copy
# of the workflow, not the PR's. It has the permission contents: write, and runs the script. This repo's
# .github/workflows/ holds the same file.
# The template is factory-cleanup.yml. "From the base branch's copy": the trigger is pull_request_target, for
# the closed type only, and there's no pull_request trigger, which would run the PR's copy. "Runs the script":
# a step with no if: reads GITHUB_EVENT_PATH. The job may have an if:. The permission may sit on the workflow or
# on that job.
source "$(dirname "$0")/../lib/factory.sh"
[ -f "$CLEANUP_WORKFLOW" ] || fail "no template $CLEANUP_WORKFLOW"
python3 "$ROOT/test/lib/yamlsub.py" "$CLEANUP_WORKFLOW" > "$FX/wf.json" || fail "the template isn't readable YAML"
jq -e '(.on // .["true"]) as $on
  | ($on | type == "object") and ($on | has("pull_request") | not)
  and ($on.pull_request_target | type == "object") and ($on.pull_request_target.types == ["closed"])' \
  "$FX/wf.json" >/dev/null \
  || fail "the template doesn't run on pull_request_target closed events alone, with no pull_request trigger"
jq -e '
  def grants: (.permissions // {}) | type == "object" and .contents == "write";
  grants as $top
  | [.jobs[]? | select(type == "object")
     | select(any(.steps[]?; type == "object" and (has("if") | not)
                  and ((.run // "") | type == "string" and test("GITHUB_EVENT_PATH"))))
     | select($top or grants)] | length > 0' "$FX/wf.json" >/dev/null \
  || fail "no job with contents: write runs a step with no if: that reads GITHUB_EVENT_PATH"
cmp -s "$CLEANUP_WORKFLOW" "$ROOT/.github/workflows/factory-cleanup.yml" \
  || fail ".github/workflows/factory-cleanup.yml isn't the same file as the template"
exit 0
