#!/usr/bin/env bash
# #15: Given the develop repo with BASE_BRANCH=release on master and no release branch, when trunk.sh runs,
# then it exits with a status other than 0. Its output names release.
source "$(dirname "$0")/../lib/factory.sh"
fx_develop_repo
fx_set master BASE_BRANCH release
fx_trunk
[ "$STATUS" != 0 ] || fail "trunk.sh exited 0"
expect_output release
