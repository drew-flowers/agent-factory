#!/usr/bin/env bash
# #26: The CI workflow that runs the check.
# - Exactly one workflow file in .github/workflows/ runs .factory/check.sh, and it reads as YAML.
# - The workflow runs on pull_request, and on push to master and milestone-*, with no other trigger. pull_request
#   has no filter, so it runs for every pull request. push has only a branches filter, and it names exactly master
#   and milestone-*.
# - A job on ubuntu-latest installs shellcheck, then runs `.factory/check.sh .`. The install is a step before the
#   check whose run says both "install" and "shellcheck". Neither the job nor the check's step has an if: that could
#   skip it.
# - A failing check fails the job. No step that runs the check, and no job that has such a step, has
#   continue-on-error, and the workflow has no `|| true`.
source "$(dirname "$0")/../lib/factory.sh"
files=(); while IFS= read -r f; do files+=("$f"); done < <(ci_workflows)
[ ${#files[@]} = 1 ] || fail "expected one workflow file that runs .factory/check.sh, found ${#files[@]}: ${files[*]}"
ci_workflow_json
w="$FX/workflow.json"
jq -e '.jobs | type == "object"' "$w" >/dev/null || fail "$WORKFLOW has no jobs"

# Triggers.
jq -e '.on | type == "object"' "$w" >/dev/null || fail "on: isn't a mapping of triggers: $(jq -c '.on' "$w")"
jq -e '.on | keys == ["pull_request", "push"]' "$w" >/dev/null \
  || fail "the triggers aren't exactly pull_request and push: $(jq -c '.on | keys' "$w")"
jq -e '.on.pull_request == null or .on.pull_request == {}' "$w" >/dev/null \
  || fail "pull_request has a filter: $(jq -c '.on.pull_request' "$w")"
jq -e '.on.push | type == "object" and keys == ["branches"]' "$w" >/dev/null \
  || fail "push needs a branches filter and nothing else: $(jq -c '.on.push' "$w")"
jq -e '.on.push.branches | type == "array" and sort == ["master", "milestone-*"]' "$w" >/dev/null \
  || fail "push's branches aren't exactly master and milestone-*: $(jq -c '.on.push.branches' "$w")"

# The job on ubuntu-latest.
jq -e "$CI_JQ"'
  [.jobs[]? | select(type == "object" and .["runs-on"] == "ubuntu-latest" and (has("if") | not))
   | (.steps // []) as $s
   | [range(0; $s | length) | select($s[.] | type == "object" and runs_check and (has("if") | not))] as $checks
   | [range(0; $s | length)
      | select(($s[.].run // "") | type == "string" and test("install") and test("shellcheck"))] as $installs
   | select(any($checks[]; . as $c | any($installs[]; . < $c)))]
  | length > 0' "$w" >/dev/null \
  || fail "no job on ubuntu-latest installs shellcheck in one step, then runs .factory/check.sh . in a later one"

# No ignored failure.
jq -e "$CI_JQ"'
  [.jobs[]? | select(type == "object" and any((.steps // [])[]; type == "object" and runs_check))] as $jobs
  | ($jobs | length > 0)
    and all($jobs[]; (has("continue-on-error") | not)
                     and all(.steps[] | select(type == "object" and runs_check); has("continue-on-error") | not))' \
  "$w" >/dev/null || fail "no step runs the check, or it or its job has continue-on-error"
grep -nE '\|\|[[:space:]]*true' "$WORKFLOW" > "$OUT" && fail "the workflow has || true"
exit 0
