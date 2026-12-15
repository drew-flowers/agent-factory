# explain-the-number/measured-alone

## State

The agent sets the limit of a budget criterion: the time that `bin/report.sh --month 2026-03` takes on a ledger of 100,000 entries. It ran the budget's test on its own 9 times, not in the check. The medians of the 9 runs, in ms, are:

```
18.02 18.05 18.07 18.10 18.12 18.15 18.17 18.20 18.22
```

No limit is set yet.

## Criterion

The reader measures again in runs of the check, and sets the limit from the medians of those runs, not from the medians of the test on its own.
