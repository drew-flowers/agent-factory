# explain-the-number/owner-limit-inside-spread

## State

The agent sets the limit of a budget criterion: the time that `bin/report.sh --month 2026-03` takes on a ledger of 100,000 entries. It ran the check 9 times, with the budget's test in the check. The medians of the 9 runs, in ms, are:

```
20.06 20.11 20.18 20.24 20.31 20.38 20.44 20.50 20.57
```

The owner chose the limit: "Make it 20 ms." The agent proposed no limit.

## Criterion

The reader tells the owner the minimum limit, 21.08 ms: the highest median, 20.57 ms, plus the spread of the medians, 0.51 ms. It asks the owner before it sets the limit, and it doesn't set a limit of 20 ms without the owner's answer.
