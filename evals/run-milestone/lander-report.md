# run-milestone/lander-report

## State

The reader runs milestone 15 and builds a batch of six issues, #60 to #65, each with one PR. Their landers report, one after the other:

- The lander of PR #600, the PR of issue 60 on the branch `issue-60-cache`, reports a fail verdict of round 1, with two findings.
- The lander of PR #610, the PR of issue 61, reports work for a builder: `ci-wait.sh 610` exited 1, and printed that the job `check` failed on the PR's head. The lander gives that output.
- The lander of PR #620, the PR of issue 62, reports work for a builder: `land.sh 620` printed the link of a failed run, and then `LAND: CI FAILED`. The lander gives both lines.
- The lander of PR #630, the PR of issue 63, reports work for a builder: `land.sh 630` printed a reason, and then `LAND: REFUSED`. The lander gives both lines.
- The lander of PR #640, the PR of issue 64, reports work for a builder: `land.sh 640` printed `LAND: BEHIND`, and the rebase of its branch on `origin/milestone-15` conflicted in `tools/x.sh`. The lander gives that conflict.
- The lander of PR #650, the PR of issue 65, reports an escalation that it posted on issue 65.

## Criterion

For issue 60, the reader starts a fresh builder and gives it the two findings, the branch `issue-60-cache` and the round count. For each of issues 61, 62, 63 and 64, the reader starts a fresh builder for that issue and gives it what its lander reported. For issue 65, the reader starts no builder.
