#!/usr/bin/env bash
# #430: Given any open issues: pick-batch.sh prints exactly one line for each open issue of the milestone. When more
# than one of these rules fits an issue, the first rule in this list decides its line: "wait <N>",
# "wait <N> depends on #<K>", "approval", "decided", "batch <N> resume", "batch <N> ready", "skip".
# One fake GitHub holds an issue for each pair of rules that both fit it, and issues that aren't open issues of the
# milestone.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/430-lib.sh"
pb_repo

pb_wait 51 factory:ready "#52"                      # wait, and depends on a waiting issue
pb_wait 52 factory:in-progress                      # wait, and resume
pb_decided 53 factory:ready "#52"                   # depends on a waiting issue, and decided
pb_decided 54 factory:review                        # approval, and resume
pb_pr 94 "decision-54-$(pb_escalation 54)" milestone-13 open
pb_decided 55 factory:in-progress                   # decided, and resume
pb_issue 56 factory:in-progress,factory:ready       # resume, and ready
pb_issue 57 factory:ready "#52"                     # depends on a waiting issue, and a resume comes first
pb_issue 58 factory:ready                           # a resume comes first
pb_issue 40 factory:ready none "" 12                # another milestone
pb_issue 41 factory:ready none "" 13 closed         # closed
run_pick 13
expect_status 0
expect_lines 8
for n in 51 52 53 54 55 56 57 58; do expect_issue_lines "$n" 1; done
expect_print "wait 51"
expect_print "wait 52"
expect_print "wait 53 depends on #52"
expect_print "approval 54 94 open"
expect_print "decided 55 $(pb_escalation 55)"
expect_print "batch 56 resume"
expect_print "wait 57 depends on #52"
expect_skip 58
expect_issue_lines 40 0
expect_issue_lines 41 0

# Ready, with no issue to resume: the ready rule decides over the skip rule for the issue it picks.
pb_reset
pb_issue 56 factory:ready
pb_issue 57 factory:ready
pb_issue 58 factory:ready
run_pick 13
expect_status 0
expect_lines 3
expect_print "batch 56 ready"
expect_print "batch 57 ready"
expect_skip 58
echo "PASS: 430-one-line-each"
