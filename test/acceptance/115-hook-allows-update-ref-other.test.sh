#!/usr/bin/env bash
# #115: Given git update-ref -d refs/factory/pr-113, when the hook judges it, then the hook allows it.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/115-lib.sh"
fx115_locked
fx115_expect 0 "git update-ref -d refs/factory/pr-113"
fx115_expect 0 "  git update-ref -d refs/factory/pr-113  "
fx115_expect 0 "git fetch -q origin && git update-ref -d refs/factory/pr-113"
exit 0
