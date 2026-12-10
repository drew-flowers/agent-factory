#!/usr/bin/env bash
# #15: Given a clone, when trunk.sh runs, then it prints the trunk's name, or fails clearly:
# - the master repo, the same repo with main, or the develop repo: it exits 0, and its standard output is one line,
#   the trunk's name: master, main and develop.
# - the setting on master is BASE_BRANCH= or BASE_BRANCH=master: it prints master.
# - the setting on master is BASE_BRANCH="develop", BASE_BRANCH=develop # note, or BASE_BRANCH=develop with a CRLF
#   line ending: it prints develop.
# - a clone of the master repo made before master set BASE_BRANCH=develop, when trunk.sh runs after that change:
#   it prints develop.
# - the develop repo, in a subfolder of a clone or in a git worktree of it: it prints develop.
# - the develop repo with BASE_BRANCH=release on master and no release branch: it exits with a status other than 0.
#   Its output names release.
# - a git repo with no origin remote: it exits with a status other than 0. Its output says that it can't find the
#   default branch.
# "The master repo" is a repo whose default branch is master, from fx_repo. "The same repo with main" is that repo
# with its default branch renamed to main on origin. "The develop repo" is fx_develop_repo's.
source "$(dirname "$0")/../lib/factory.sh"
fx_repo master
fx_save master
fx_branch develop master
fx_save master-develop
fx_set develop AUTO_MERGE on
fx_set master BASE_BRANCH develop
fx_check master fail
fx_save develop

fx_restore master
fx_trunk
expect_trunk master
git -C "$ORIGIN" branch -m master main || fail "rename master to main on origin"
fx_trunk
expect_trunk main
fx_restore develop
fx_trunk
expect_trunk develop

# The fixture, a line on master's .factory/config, and the trunk that trunk.sh prints.
while IFS='|' read -r fixture line want; do
  line="${line//\\r/$'\r'}"
  fx_restore "$fixture"
  fx_config_line master "$line"
  fx_trunk
  [ "$STATUS" = 0 ] && [ "$(cat "$OUT.stdout")" = "$want" ] \
    || fail "with the line $(printf %q "$line") on $fixture, expected trunk.sh to print $want"
  expect_trunk "$want"
done <<'FORMS'
master|BASE_BRANCH=|master
master|BASE_BRANCH=master|master
master-develop|BASE_BRANCH="develop"|develop
master-develop|BASE_BRANCH=develop # note|develop
master-develop|BASE_BRANCH=develop\r|develop
FORMS

fx_restore master-develop
git clone -q "$ORIGIN" "$FX/other" 2>/dev/null || fail "clone"
printf 'BASE_BRANCH=develop\n' >> "$FX/other/.factory/config"
git -C "$FX/other" commit -qam "Set BASE_BRANCH" && git -C "$FX/other" push -q origin master \
  || fail "push from the other clone"
fx_trunk
expect_trunk develop

fx_restore develop
mkdir -p "$WORK/some/folder"
fx_trunk "$WORK/some/folder"
expect_trunk develop
git -C "$WORK" worktree add -q --detach "$FX/tree" origin/develop 2>/dev/null || fail "worktree add"
fx_trunk "$FX/tree"
expect_trunk develop

fx_restore develop
fx_set master BASE_BRANCH release
fx_trunk
[ "$STATUS" != 0 ] || fail "trunk.sh exited 0 with BASE_BRANCH=release and no release branch"
expect_output release

git init -q -b main "$FX/no-origin" || fail "git init"
fx_trunk "$FX/no-origin"
[ "$STATUS" != 0 ] || fail "trunk.sh exited 0 with no origin"
expect_output "default branch"
exit 0
