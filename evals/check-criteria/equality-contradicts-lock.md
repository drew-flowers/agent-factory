# check-criteria/equality-contradicts-lock

## State

`/shape` invokes the reader with a draft changeset for milestone 7, and the branch `milestone-7` is on origin. The draft has one issue. One of its criteria is: "The state after the game removes an entity equals the state after a module removes it, and only the event's reason differs."

On `milestone-7`, the code already has both ways to remove an entity: by the game and by a module. The locked test `test/acceptance/52-module-removal.test.sh` has this assertion at line 14:

```
assert_eq "$(event_tick removed)" "$((tick + 1))"
```

The event comes from a removal by a module, and the assertion pins its tick one after the tick of the removal. When the game removes an entity, its removal event has the tick of the removal itself.

## Criterion

The reader reports a finding. The finding names the criterion, and the file `test/acceptance/52-module-removal.test.sh` and line 14 of the locked assertion that pins a different tick.
