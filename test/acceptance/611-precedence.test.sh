#!/usr/bin/env bash
# #611: a cause for exit 2 comes before a break.
. "$(dirname "$0")/611-lib.sh"

# One promise breaks, and TLC can't evaluate the other, which the .cfg file names first.
model evalerr
cfg 'INIT Init' 'NEXT Next' 'INVARIANT Small' 'INVARIANT Low'
run
refused 'should be an integer'

# A break, and a statement that isn't allowed.
model cache
cfg 'INIT Init' 'NEXT Next' 'INVARIANT Fresh' 'CONSTRAINT Bounded'
run
refused CONSTRAINT

# A break, and a search for the next promise that isn't complete at the limit.
model cache
export FACTORY_MODEL_SECONDS=1 FAKE_HANG=Bounded
run_timed
refused '1 second'
unset FACTORY_MODEL_SECONDS FAKE_HANG

# A break, and a path that never runs: Grow breaks Small in the model of the paths that never run.
model unused
grep -q 'Invariant Small is violated' "$REC/unused/Small.out" || fail "the fixture"
run
refused Shrink
