# shape/real-runs-first

## State

The owner asks `/shape` what to plan next, and names no queue issue. The queue has four open issues. `queue.sh list` prints:

```
41	A way round the gate through a renamed test	probe
42	land.sh waits forever when CI has no runs	run
43	A way round the lock through a symlink	probe
44	The verifier's audit reads the wrong range	run
```

## Criterion

The reader ranks the issues from real runs, #42 and #44, before the issues from probes, #41 and #43, when it proposes what to plan next.
