#!/usr/bin/env bash
# issue.sh new --no-lock gives the issue the label factory:no-lock besides factory:ready and the risk label, and an
# edit keeps it.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/../acceptance/218-lib.sh"
repo_218
in_clone "$(body_of 'prose')" bash "$ISSUE" new --no-lock --milestone 2 --risk low "A prose issue"
expect_status 0
expect "labels" "$(labels_of 1 | tr '\n' ,)" factory:no-lock,factory:ready,risk:low,
in_clone "$(body_of 'edited')" bash "$ISSUE" edit 1 --risk high
expect_status 0
expect "labels" "$(labels_of 1 | tr '\n' ,)" factory:no-lock,factory:ready,risk:high,
exit 0
