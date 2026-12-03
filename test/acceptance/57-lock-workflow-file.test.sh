#!/usr/bin/env bash
# #57: Given the workflow template in skills/shape/templates/, it runs on issue_comment events of type created,
# has the permissions contents: write and issues: write, and runs the script. This repo's .github/workflows/
# holds the same file.
# The template is factory-lock.yml. "Runs the script": a step with no if: runs the code that reads
# GITHUB_EVENT_PATH. The job may have an if:, so that other comments don't start a runner. The permissions may
# sit on the workflow or on that job.
source "$(dirname "$0")/../lib/factory.sh"
[ -f "$LOCK_WORKFLOW" ] || fail "no template $LOCK_WORKFLOW"
python3 "$ROOT/test/lib/yamlsub.py" "$LOCK_WORKFLOW" > "$FX/wf.json" || fail "the template isn't readable YAML"
# YAML reads a bare `on:` key as true, so accept either spelling.
jq -e '(.on // .["true"]) as $on
  | ($on | type == "object") and ($on.issue_comment | type == "object")
  and ($on.issue_comment.types == ["created"])' "$FX/wf.json" >/dev/null \
  || fail "the template doesn't run on issue_comment events of type created, and only those"
jq -e '
  def grants: (.permissions // {}) | type == "object" and .contents == "write" and .issues == "write";
  grants as $top
  | [.jobs[]? | select(type == "object")
     | select(any(.steps[]?; type == "object" and (has("if") | not)
                  and ((.run // "") | type == "string" and test("GITHUB_EVENT_PATH"))))
     | select($top or grants)] | length > 0' "$FX/wf.json" >/dev/null \
  || fail "no job with contents: write and issues: write runs a step with no if: that reads GITHUB_EVENT_PATH"
cmp -s "$LOCK_WORKFLOW" "$ROOT/.github/workflows/factory-lock.yml" \
  || fail ".github/workflows/factory-lock.yml isn't the same file as the template"
exit 0
