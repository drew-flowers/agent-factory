#!/usr/bin/env bash
# #662: Given an amendment acceptance/5.1 on origin that changes the test and adds a helper that the test reads,
# base-check.sh main 5 runs the test and the helper of acceptance/5.1.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/326-lib.sh"
source "$(dirname "$0")/662-lib.sh"

base_repo
fx_issue_branch 5 main
issue_test 5
fx_commit_here "Add acceptance tests for #5"
fx_lock_ref tag acceptance/5
echo 'word=from-the-helper' > "$WORK/test/acceptance/5-helper.sh"
rec_line test/acceptance/5.test.sh amended '. test/acceptance/5-helper.sh; echo "$word" >> "$REC_RAN"; [ -f change-5.txt ]'
fx_commit_here "Amend acceptance tests for #5"
fx_lock_ref tag acceptance/5.1
finish_pr
export REC_RAN="$REC/ran"
base_check main 5
expect_status 1
expect_ran amended from-the-helper
exit 0
