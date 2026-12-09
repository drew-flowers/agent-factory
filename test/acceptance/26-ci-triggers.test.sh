#!/usr/bin/env bash
# #26: The workflow runs on pull_request, and on push to master and milestone-*, with no other trigger.
# pull_request has no filter, so it runs for every pull request. push has only a branches filter, and it
# names exactly master and milestone-*.
source "$(dirname "$0")/../lib/factory.sh"
ci_workflow_json
w="$FX/workflow.json"
jq -e '.on | type == "object"' "$w" >/dev/null || fail "on: isn't a mapping of triggers: $(jq -c '.on' "$w")"
jq -e '.on | keys == ["pull_request", "push"]' "$w" >/dev/null \
  || fail "the triggers aren't exactly pull_request and push: $(jq -c '.on | keys' "$w")"
jq -e '.on.pull_request == null or .on.pull_request == {}' "$w" >/dev/null \
  || fail "pull_request has a filter: $(jq -c '.on.pull_request' "$w")"
jq -e '.on.push | type == "object" and keys == ["branches"]' "$w" >/dev/null \
  || fail "push needs a branches filter and nothing else: $(jq -c '.on.push' "$w")"
jq -e '.on.push.branches | type == "array" and sort == ["master", "milestone-*"]' "$w" >/dev/null \
  || fail "push's branches aren't exactly master and milestone-*: $(jq -c '.on.push.branches' "$w")"
