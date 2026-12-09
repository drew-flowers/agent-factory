#!/usr/bin/env bash
# #115: Given git switch -c issue-200-x origin/main && cp a.sh test/acceptance/, when the hook judges it, then the
# hook allows it.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/115-lib.sh"
fx115_locked
fx115_expect 0 "git switch -c issue-200-x origin/main && cp a.sh test/acceptance/"
exit 0
