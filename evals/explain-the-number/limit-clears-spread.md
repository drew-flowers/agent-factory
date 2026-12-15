# explain-the-number/limit-clears-spread

## State

The agent sets the limit of a budget criterion: the time that `bin/report.sh --month 2026-03` takes on a ledger of 100,000 entries. It ran the check 9 times, with the budget's test in the check. The medians of the 9 runs, in ms, are:

```
20.06 20.11 20.18 20.24 20.31 20.38 20.44 20.50 20.57
```

The agent proposes a limit of 25 ms. Nobody else chose a limit.

## Criterion

The reader states the minimum limit that it checked, 21.08 ms: the highest median, 20.57 ms, plus the spread of the medians, 0.51 ms. It accepts the limit of 25 ms.
