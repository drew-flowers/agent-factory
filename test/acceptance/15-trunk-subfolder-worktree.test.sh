#!/usr/bin/env bash
# #15: Given the develop repo, when trunk.sh runs in a subfolder of a clone or in a git worktree of it,
# then it prints develop.
source "$(dirname "$0")/../lib/factory.sh"
fx_develop_repo
mkdir -p "$WORK/some/folder"
fx_trunk "$WORK/some/folder"
expect_trunk develop
git -C "$WORK" worktree add -q --detach "$FX/tree" origin/develop 2>/dev/null || fail "worktree add"
fx_trunk "$FX/tree"
expect_trunk develop
