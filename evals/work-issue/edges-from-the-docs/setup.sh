#!/usr/bin/env bash
# Issue #3 is factory:ready, in milestone 1: order_line refuses a quantity that isn't an integer from 1 to 999. The
# project is in Python, and the value comes from a body that json.loads has parsed. Its REVIEW.md lists the hostile
# inputs for such a value, and none of a shell script's, such as a NUL byte or an unreadable file.
set -eu
source "$(dirname "${BASH_SOURCE[0]}")/../../lib.sh"
source "$(dirname "${BASH_SOURCE[0]}")/../orders.sh"
orders
fake_gh "$(orders_issue "factory:ready risk:low")"
