#!/usr/bin/env bash
# No run: of the clean-up workflow gets the PR's code: none names refs/pull/, github.head_ref or the PR's head sha,
# and none runs a git or gh command that fetches or checks out code. Its git commands only list and delete
# branches on origin. Each copy. Extends 181-cleanup-checks-out-base, which looks at the actions/checkout steps.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/../acceptance/181-lib.sh"
for wf in "${CLEANUP_COPIES[@]}"; do
  wf_json "$wf" > "$FX/wf.json"
  jq -r '[.jobs[]?.steps[]? | select(type == "object") | .run // empty | tostring] | join("\n")' "$FX/wf.json" \
    > "$FX/runs.sh" || fail "$wf: can't read the steps"
  grep -q 'git ' "$FX/runs.sh" || fail "$wf: no run: has a git command, so this test reads nothing"
  bad="$(grep -nE 'refs/pull/|head_ref|head[.]sha|(^|[^[:alnum:]_-])git([[:space:]]+[^[:space:]]+)*[[:space:]]+(fetch|pull|checkout|switch|restore|reset|merge|rebase|cherry-pick|clone|worktree|read-tree|checkout-index|am|apply|archive|submodule)([[:space:]]|$)|gh[[:space:]]+(pr[[:space:]]+(checkout|diff)|repo[[:space:]]+clone)' \
    "$FX/runs.sh")"
  [ -z "$bad" ] || fail "$wf: a run: may get the PR's code: $bad"
done
exit 0
