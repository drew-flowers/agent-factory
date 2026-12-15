#!/usr/bin/env bash
# #430: Given no issue to resume, and open factory:ready issues whose "Depends on" issues are all closed: pick-batch.sh
# prints "batch <N> ready" for up to <P> issues, chosen in this order: type:bug issues first, then by the lowest
# number. It adds an issue only while its Touches overlap no Touches of an issue already in the batch. An issue with
# no "## Touches" section is in a batch only when it is the first issue chosen, and then alone. It prints
# "skip <N> <reason>" for each other open issue that an earlier rule doesn't name, with a reason.
# Each case starts from the same fake GitHub, with <P> 2 from .factory/config unless the case sets FACTORY_PARALLEL.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/430-lib.sh"
pb_repo

# A bug comes before a lower number, and <P> limits the batch.
pb_reset
pb_issue 70 factory:ready
pb_issue 71 factory:ready
pb_issue 72 type:bug,factory:ready
run_pick 13
expect_status 0
expect_print "batch 72 ready"
expect_print "batch 70 ready"
expect_skip 71
expect_no_batch 71

# The lowest number first. With <P> 3, an issue whose Touches overlap an issue in the batch is skipped, and the next
# issue that overlaps none is added.
pb_reset
pb_issue 73 factory:ready none "skills/a/SKILL.md"
pb_issue 74 factory:ready none "skills/a/"
pb_issue 75 factory:ready none "skills/b/SKILL.md test/x.test.sh"
pb_issue 76 factory:ready none "test/"
pb_issue 77 factory:ready none "docs/c.md"
FACTORY_PARALLEL=3 run_pick 13
expect_status 0
expect_print "batch 73 ready"
expect_skip 74
expect_print "batch 75 ready"
expect_skip 76
expect_print "batch 77 ready"
expect_lines 5

# An issue with no "## Touches" section, chosen first: it is alone in the batch.
pb_reset
pb_issue 78 factory:ready none -
pb_issue 79 factory:ready
run_pick 13
expect_status 0
expect_print "batch 78 ready"
expect_skip 79
expect_lines 2

# An issue with no "## Touches" section, not chosen first: it isn't in the batch.
pb_reset
pb_issue 80 factory:ready
pb_issue 81 factory:ready none -
pb_issue 82 factory:ready
run_pick 13
expect_status 0
expect_print "batch 80 ready"
expect_skip 81
expect_print "batch 82 ready"

# "Depends on": an issue whose dependencies are all closed is ready, inside the milestone or outside it. An issue with
# an open dependency is skipped, and so are open issues that aren't factory:ready.
pb_reset
pb_issue 9 "" none "" 12 closed
pb_issue 83 factory:ready none "" 13 closed
pb_issue 10 "" none "" 12
pb_issue 84 factory:ready "#83, #9"
pb_issue 85 type:bug,factory:ready "#10"
pb_issue 86 factory:ready "- #84 (it gives the script)"
pb_issue 87 factory:needs-refinement
pb_issue 88 factory:flagged
run_pick 13
expect_status 0
expect_print "batch 84 ready"
expect_no_batch 85
expect_skip 85
expect_no_batch 86
expect_skip 86
expect_skip 87
expect_skip 88
expect_lines 5
echo "PASS: 430-ready"
