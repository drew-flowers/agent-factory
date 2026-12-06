#!/usr/bin/env bash
# #229: Given a run, then the agent's claude -p call has --plugin-dir set to the checkout that eval.sh runs from,
# and its environment has no GH_TOKEN or GITHUB_TOKEN.
source "$(dirname "$0")/229-lib.sh"

scenario evalmark s1 "the agent says hello"
export GH_TOKEN=gh-secret GITHUB_TOKEN=github-secret
run_eval --runs 1 "$SC"
expect_status 0
[ "$(ncalls agent)" = 1 ] || fail "expected one agent call, got $(ncalls agent)"
call="$(calls agent)"
args "$call" | grep -qxE -e '-p|--print' || fail "the agent's call has no -p: $(args "$call" | tr '\n' ' ')"
dir="$(opt "$call" --plugin-dir)"
[ -n "$dir" ] || fail "the agent's call has no --plugin-dir"
[ "$(real "$dir")" = "$CO" ] || fail "--plugin-dir is $dir, not the checkout eval.sh runs from: $CO"
! env_of "$call" GH_TOKEN || fail "the agent's environment has GH_TOKEN"
! env_of "$call" GITHUB_TOKEN || fail "the agent's environment has GITHUB_TOKEN"
! grep -q -e gh-secret -e github-secret "$call/env" || fail "the agent's environment holds a token's value"
exit 0
