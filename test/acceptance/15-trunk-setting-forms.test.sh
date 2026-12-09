#!/usr/bin/env bash
# #15: Given the setting on master is BASE_BRANCH="develop", BASE_BRANCH=develop # note, or BASE_BRANCH=develop
# with a CRLF line ending, when trunk.sh runs, then it prints develop.
source "$(dirname "$0")/../lib/factory.sh"
for line in 'BASE_BRANCH="develop"' 'BASE_BRANCH=develop # note' $'BASE_BRANCH=develop\r'; do
  ( source "$(dirname "$0")/../lib/factory.sh"
    fx_repo master
    fx_branch develop master
    fx_config_line master "$line"
    fx_trunk
    expect_trunk develop ) || { echo "with the line: $(printf %q "$line")" >&2; exit 1; }
done
