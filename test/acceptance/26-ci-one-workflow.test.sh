#!/usr/bin/env bash
# #26: Exactly one workflow file in .github/workflows/ runs .factory/check.sh, and it reads as YAML.
source "$(dirname "$0")/../lib/factory.sh"
files=(); while IFS= read -r f; do files+=("$f"); done < <(ci_workflows)
[ ${#files[@]} = 1 ] || fail "expected one workflow file that runs .factory/check.sh, found ${#files[@]}: ${files[*]}"
ci_workflow_json
jq -e '.jobs | type == "object"' "$FX/workflow.json" >/dev/null || fail "$WORKFLOW has no jobs"
