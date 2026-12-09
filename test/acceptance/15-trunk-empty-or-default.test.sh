#!/usr/bin/env bash
# #15: Given the setting on master is BASE_BRANCH= or BASE_BRANCH=master, when trunk.sh runs, then it
# prints master.
source "$(dirname "$0")/../lib/factory.sh"
for line in 'BASE_BRANCH=' 'BASE_BRANCH=master'; do
  ( source "$(dirname "$0")/../lib/factory.sh"
    fx_repo master
    fx_config_line master "$line"
    fx_trunk
    expect_trunk master ) || { echo "with the line: $line" >&2; exit 1; }
done
