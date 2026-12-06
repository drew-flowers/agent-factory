#!/usr/bin/env bash
# #174: The bans cover the shell scripts under test/ too: given this repo's .factory/bans and tracked scripts under
# test/ that each hold one banned line, then bans.sh prints a line for each.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/174-lib.sh"
fx_repo_bans
fx_each_banned test/acceptance/1-a .test.sh
fx_each_banned test/lib/b .sh
fx_rule_run
expect_status 1
expect_lines 10
i=0
while [ "$i" -lt 5 ]; do
  expect_finding "test/acceptance/1-a$i.test.sh:2: " ""
  expect_finding "test/lib/b$i.sh:2: " ""
  i=$((i + 1))
done
exit 0
