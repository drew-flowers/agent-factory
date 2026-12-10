#!/usr/bin/env bash
# #125: Given a tag-fetching clone, when trunk.sh runs, then it prints the trunk's name and exits 0, and the
# clone's tags still name the same commits. Both with no BASE_BRANCH, where the trunk is main, and with
# BASE_BRANCH=develop on main.
# "A tag-fetching clone" has remote.origin.tagOpt=--tags, and a tag at another commit than origin's tag of the
# same name. See 125-lib.sh. Each case starts from the saved fixture "repo", a repo from fx_repo main.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/125-lib.sh"
fx_repo main
fx_save repo
( fx_restore repo
  tag_fetching_clone
  fx_trunk
  expect_trunk main
  expect_tags_kept ) || exit 1
( fx_restore repo
  fx_branch develop main
  fx_set main BASE_BRANCH develop
  tag_fetching_clone
  fx_trunk
  expect_trunk develop
  expect_tags_kept ) || exit 1
exit 0
