#!/usr/bin/env bash
# #181: The ubuntu-latest job of check.yml installs the shellcheck that .factory/check.sh names when shellcheck is
# missing: the package in its message "pip install <package>".
# "Installs": a step before the check's step whose run names that package as a word, after "install".
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/181-lib.sh"
pkg="$(grep -oE "shellcheck isn't installed: pip install [A-Za-z0-9_.-]+" "$ROOT/.factory/check.sh" | head -n 1)"
pkg="${pkg##* }"
[ -n "$pkg" ] || fail ".factory/check.sh names no package to install shellcheck from"
wf_json "$CHECK_WORKFLOW" > "$FX/workflow.json"
jq -e --arg p "$pkg" "$CI_JQ"'
  [.jobs[]? | select(type == "object" and .["runs-on"] == "ubuntu-latest")
   | (.steps // []) as $s
   | [range(0; $s | length) | select($s[.] | type == "object" and runs_check)] as $checks
   | [range(0; $s | length)
      | select(($s[.].run // "") | type == "string"
               and test("install([[:space:]].*)?[[:space:]]" + ($p | gsub("[.]"; "[.]")) + "([[:space:]]|$)"))] as $installs
   | select(any($checks[]; . as $c | any($installs[]; . < $c)))]
  | length > 0' "$FX/workflow.json" >/dev/null \
  || fail "no ubuntu-latest job installs $pkg before it runs .factory/check.sh ."
exit 0
