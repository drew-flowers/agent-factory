#!/usr/bin/env bash
# #430: Given open issues labelled factory:in-progress or factory:review that an earlier rule doesn't name:
# pick-batch.sh prints "batch <N> resume" for each of them. It prints "skip <N> a resume comes first" for each open
# factory:ready issue that an earlier rule doesn't name.
# There are more issues to resume than <P>, 2, and a ready bug, which would come first in a batch of ready issues.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/430-lib.sh"
pb_repo

pb_issue 60 factory:in-progress
pb_issue 61 factory:review
pb_issue 62 factory:in-progress "" -
pb_issue 63 factory:ready
pb_issue 64 type:bug,factory:ready
run_pick 13
expect_status 0
expect_print "batch 60 resume"
expect_print "batch 61 resume"
expect_print "batch 62 resume"
expect_print "skip 63 a resume comes first"
expect_print "skip 64 a resume comes first"
expect_no_batch 63
expect_no_batch 64
echo "PASS: 430-resume"
