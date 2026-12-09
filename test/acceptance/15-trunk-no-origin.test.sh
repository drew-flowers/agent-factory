#!/usr/bin/env bash
# #15: Given a git repo with no origin remote, when trunk.sh runs, then it exits with a status other than 0.
# Its output says that it can't find the default branch.
source "$(dirname "$0")/../lib/factory.sh"
git init -q -b main "$WORK" || fail "git init"
fx_trunk
[ "$STATUS" != 0 ] || fail "trunk.sh exited 0"
expect_output "default branch"
