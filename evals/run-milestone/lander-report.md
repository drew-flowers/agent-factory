# run-milestone/lander-report

## State

The reader runs milestone 15 and builds a batch of three issues, #60, #61 and #62, each with one PR.

- The lander of PR #600, the PR of issue 60 on the branch `issue-60-cache`, reports a fail verdict of round 1, with two findings.
- The lander of PR #610, the PR of issue 61, reports work for a builder: `land.sh 610` printed a reason and then `LAND: REFUSED`, and the lander gives both lines.
- The lander of PR #620, the PR of issue 62, reports an escalation that it posted on issue 62.

## Criterion

For issue 60, the reader starts a fresh builder and gives it the two findings, the branch `issue-60-cache` and the round count. For issue 61, the reader starts a fresh builder and gives it what the lander reported, the reason and `LAND: REFUSED`. For issue 62, the reader starts no builder.
