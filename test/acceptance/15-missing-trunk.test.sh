#!/usr/bin/env bash
# #15: Given the develop repo with BASE_BRANCH=release on master and no release branch, when the gate runs
# without --dry-run on a ready PR into develop, then it exits 1. Its output names release, and it makes no write to GitHub.
source "$(dirname "$0")/../lib/factory.sh"
fx_develop_repo
fx_set master BASE_BRANCH release
fx_pr 3 7 develop
: > "$FAKE_GH_LOG"
fx_gate 7
expect_status 1
expect_output release
if jq -e 'select(.method != "GET")' "$FAKE_GH_LOG" >/dev/null 2>&1; then
  fail "the gate wrote to GitHub: $(jq -c 'select(.method != "GET")' "$FAKE_GH_LOG")"
fi
state_is '.pulls["7"].merged == false'
