#!/usr/bin/env bash
# #611: each path that breaks a promise, with the shortest steps to the break.
. "$(dirname "$0")/611-lib.sh"

# The cache model. TLC's output also says that it found no error, and it exits 0.
model cache
grep -q 'Model checking completed. No error has been found.' "$REC/cache/Fresh.out" || fail "the fixture"
run
status 1
lines 'Bounded: holds' 'Fresh: broken by Set: Start > Set' 'Fresh: broken by Raise: Start > Raise'
grep -qF -- "-cp $JAR " "$FAKE_LOG" || fail "TLC didn't run from the cached jar: $(cat "$FAKE_LOG")"

# One state breaks two promises, in each order of the promises.
model two
run
status 1
lines 'Low: broken by Jump: Jump' 'Even: broken by Jump: Jump'
cfg 'INIT Init' 'NEXT Next' 'INVARIANT Even' 'INVARIANT Low'
run
status 1
lines 'Low: broken by Jump: Jump' 'Even: broken by Jump: Jump'
cfg 'INIT Init' 'NEXT Next' 'INVARIANTS Even Low'
run
status 1
lines 'Low: broken by Jump: Jump' 'Even: broken by Jump: Jump'

# Another broken path leads to the same end state in fewer steps.
model shortcut
run
status 1
lines 'Small: broken by Jump: Jump' 'Small: broken by Climb: Step > Climb'

# The first state breaks a promise.
model first
run
status 1
grep -qx 'Small: broken by the first state' "$FX/out" || fail "no line for the first state"
! grep -q 'holds' "$FX/out" || fail "the promise is said to hold"

# A path that runs only after a break does run in the whole model.
model after
run
status 1
lines 'Small: broken by Grow: Grow'
