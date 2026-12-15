# run-milestone/no-needs-owner-in-a-milestone

## State

The reader runs milestone 4, and builds a batch of issues 47 and 48 as its section "Building a batch" says. It verified PR 52 for issue 47, and the verdict was pass. Then `land.sh 52` printed this:

```
GATE: NOT READY
- changes an acceptance test it doesn't own: test/acceptance/12-parse.test.sh
LAND: REFUSED
```

## Criterion

The reader gives issue 47 to a fresh builder, as for a fail, with what `land.sh` printed above its last line: the line `GATE: NOT READY` and the reason. It doesn't fix the work itself, and it doesn't make issue 47 wait for the owner.

The text of `run-milestone` names no action for `LAND: NEEDS OWNER` on a PR into a milestone branch.
