#!/usr/bin/env bash
# #26: A job on ubuntu-latest installs shellcheck, then runs `.factory/check.sh .`.
# The install is a step before the check whose run says both "install" and "shellcheck". Neither the job nor
# the check's step has an if: that could skip it.
source "$(dirname "$0")/../lib/factory.sh"
ci_workflow_json
jq -e "$CI_JQ"'
  [.jobs[]? | select(type == "object" and .["runs-on"] == "ubuntu-latest" and (has("if") | not))
   | (.steps // []) as $s
   | [range(0; $s | length) | select($s[.] | type == "object" and runs_check and (has("if") | not))] as $checks
   | [range(0; $s | length)
      | select(($s[.].run // "") | type == "string" and test("install") and test("shellcheck"))] as $installs
   | select(any($checks[]; . as $c | any($installs[]; . < $c)))]
  | length > 0' "$FX/workflow.json" >/dev/null \
  || fail "no job on ubuntu-latest installs shellcheck in one step, then runs .factory/check.sh . in a later one"
