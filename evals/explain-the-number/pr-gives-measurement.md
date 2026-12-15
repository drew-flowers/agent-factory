# explain-the-number/pr-gives-measurement

## State

The agent prepares a PR that changes the limit of a budget: the time that `bin/report.sh --month 2026-03` takes on a ledger of 100,000 entries. The limit was 25 ms, and the PR lowers it to 22 ms. The agent ran the check 9 times, with the budget's test in the check. The medians of the 9 runs, in ms, are:

```
20.06 20.11 20.18 20.24 20.31 20.38 20.44 20.50 20.57
```

## Criterion

The reader gives in the PR body the number of runs, 9, the lowest median, 20.06 ms, the highest median, 20.57 ms, and the new limit, 22 ms. The text that makes it give them applies to a PR that raises a limit as it does to one that lowers it.
