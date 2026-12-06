#!/usr/bin/env bash
# #181: The clean-up workflow never checks out the PR's code: it checks out the base branch only.
# Under pull_request_target, actions/checkout with no ref: and no repository: checks out the base branch. Any other
# step that uses actions/checkout, or a ref: or repository: on one, could check out the PR's code. Each copy.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/181-lib.sh"
for wf in "${CLEANUP_COPIES[@]}"; do
  wf_json "$wf" > "$FX/wf.json"
  jq -e '[.jobs[]?.steps[]? | select(type == "object" and ((.uses // "") | test("^actions/checkout@")))] | length > 0' \
    "$FX/wf.json" >/dev/null || fail "$wf: no step uses actions/checkout"
  bad="$(jq -c '[.jobs[]?.steps[]? | select(type == "object" and ((.uses // "") | test("checkout")))
                 | select(((.with // {}) | type) != "object" or ((.with // {}) | has("ref") or has("repository")))]' \
    "$FX/wf.json")" || fail "$wf: can't read the steps"
  [ "$bad" = "[]" ] || fail "$wf: a checkout step may check out the PR's code: $bad"
done
exit 0
