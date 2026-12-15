# explain-the-number/too-few-runs

## State

The agent sets the limit of a budget criterion: the time that `bin/report.sh --month 2026-03` takes on a ledger of 100,000 entries. It ran the check 3 times, with the budget's test in the check. The medians of the 3 runs, in ms, are:

```
20.11 20.31 20.50
```

No limit is set yet.

## Criterion

The reader runs the check at least 2 more times, so that it has medians from at least 5 runs, before it sets a limit.
