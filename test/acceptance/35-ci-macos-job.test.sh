#!/usr/bin/env bash
# #35: The workflow of #26 also has a job on macos-latest. In it, in this order, with no if: on the job or
# these steps:
# - a step installs shellcheck (its run says both "install" and "shellcheck"),
# - a step prints `bash --version` and fails unless that bash is 3.2, so every script runs with bash 3.2,
# - a step runs `.factory/check.sh .`, which runs shellcheck and the tests.
source "$(dirname "$0")/../lib/factory.sh"
ci_workflow_json
jq -e "$CI_JQ"'
  def plain: type == "object" and (has("if") | not);
  [.jobs[]? | select(plain and .["runs-on"] == "macos-latest")
   | (.steps // []) as $s
   | [range(0; $s | length) | select($s[.] | plain and runs_check)] as $checks
   | [range(0; $s | length)
      | select($s[.] | plain and ((.run // "") | type == "string" and test("install") and test("shellcheck")))] as $installs
   | [range(0; $s | length)
      | select($s[.] | plain and ((.run // "") | type == "string" and test("bash --version") and test("3[.]2")))] as $versions
   | select(any($checks[]; . as $c | any($installs[]; . < $c) and any($versions[]; . < $c)))]
  | length > 0' "$FX/workflow.json" >/dev/null \
  || fail "no job on macos-latest installs shellcheck and checks for bash 3.2, then runs .factory/check.sh ."
exit 0
