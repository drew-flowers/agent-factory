#!/usr/bin/env bash
# #15: Given a clone of the master repo made before master set BASE_BRANCH=develop, when trunk.sh runs after
# that change, then it prints develop.
source "$(dirname "$0")/../lib/factory.sh"
fx_repo master
fx_branch develop master
# Another clone makes the change, so the clone in $WORK still has the old master.
git clone -q "$ORIGIN" "$FX/other" 2>/dev/null || fail "clone"
printf 'BASE_BRANCH=develop\n' >> "$FX/other/.factory/config"
git -C "$FX/other" commit -qam "Set BASE_BRANCH" && git -C "$FX/other" push -q origin master || fail "push from the other clone"
fx_trunk
expect_trunk develop
