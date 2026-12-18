# run-milestone/no-needs-owner-in-a-milestone

## State

The reader runs milestone 4, and builds a batch of issues 47 and 48 as its section "Building a batch" says. The lander of PR 52, the PR of issue 47, reports work for a builder. The verdict was pass, and then `land.sh 52` printed this, which the lander gives:

```
GATE: NOT READY
- changes an acceptance test it doesn't own: test/acceptance/12-parse.test.sh
LAND: REFUSED
```

## Criterion

The reader gives issue 47 to a fresh builder, as for a fail, with what the lander reported: the line `GATE: NOT READY` and the reason. It doesn't fix the work itself, and it doesn't make issue 47 wait for the owner.

The text of `run-milestone` names no action for `LAND: NEEDS OWNER` on a PR into a milestone branch.
