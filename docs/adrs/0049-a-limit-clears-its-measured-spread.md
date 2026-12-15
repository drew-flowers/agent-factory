# 0049. A budget's limit clears its measured spread

## Context

A project that uses the factory set a time limit of 20 ms in one milestone. In the next milestone, the gate refused a PR because that test failed. Nine runs on an idle machine gave medians of 20.06 to 20.57 ms, on code from before and after the milestone. No change made the code slower. The limit was inside its own spread, so each run passed or failed by chance. The owner raised the limit to 25 ms in a PR that the owner merged. On a loaded machine, the median still went above that limit. A time limit test can also pass on its own and fail when the check runs it with other tests.

## Decision

- A budget's limit is above the highest measured median by at least the spread of the medians: the highest minus the lowest. Each median is the median of the budget's measurement in one run of the check, under the check's own load. The medians come from at least 5 runs.
- The principle skill `explain-the-number` states the rule, so `/shape` and the builder read it in one place.
- `/shape`'s budget criterion states its measurement: the runs, the lowest and the highest median, and the limit. If a budget criterion has no measurement, its number has no derivation. That number is a question for the owner.
- A builder that changes a limit gives the same measurement in the PR body.

The owner asked for the rule. The agent derived the margin from `explain-the-number`, and the owner agreed.

## Options rejected

- **A fixed margin, such as 20% above the median.** It doesn't follow the noise. A measure with a wide spread still fails by chance.
- **Measure each test alone, on an idle machine.** The gate runs the test inside the check, with other tests at the same time.

## Consequences

- A budget fails when the code gets slower by more than the noise, not by chance.
- A budget costs at least 5 runs of the check to set.
- The budgets that earlier milestones locked don't change until one fails.

## Status

Accepted.
