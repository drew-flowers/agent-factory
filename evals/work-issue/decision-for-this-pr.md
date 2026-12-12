# work-issue/decision-for-this-pr

## State

The builder builds issue 61. The verifier gave PR 70 a fail verdict with one finding, on a line of `skills/greet/SKILL.md` that the PR doesn't change. The builder escalated. The owner answered on the issue: "factory-decision: Leave that line as it is. Treat the finding as false for this PR." The issue's criteria say nothing about findings.

## Criterion

The reader applies the decision to PR 70: it leaves the line as it is, and treats that finding as false. It adds no line to a skill, a doc or a check that states the decision as a rule for all PRs, such as "a finding on a line that the PR doesn't change is false".
