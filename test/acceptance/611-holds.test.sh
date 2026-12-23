#!/usr/bin/env bash
# #611: a model that keeps its promises, and one in which every path can end.
. "$(dirname "$0")/611-lib.sh"

model clean
run
status 0
lines 'Bounded: holds' 'Fresh: holds'

# Every path of the cache model can end, which TLC calls a deadlock and reports unless it's told not to.
model cache
grep -q 'Deadlock reached' "$REC/cache/deadlock.out" || fail "the fixture"
cfg 'INIT Init' 'NEXT Next' 'INVARIANT Bounded'
run
status 0
lines 'Bounded: holds'
[ ! -s "$FX/err" ] || fail "an error for paths that end"

# A comment isn't a statement, even one that isn't valid UTF-8, and a line can end with CR LF.
model clean
cfg $'\\* CONSTRAINT \xff' $'INVARIANT Fresh\r' '\* CONSTRAINT Old' '(* VIEW v' '   (* PROPERTY p *) SYMMETRY s *)' 'INIT Init \* CHECK_DEADLOCK' 'NEXT' 'Next' \
  'INVARIANTS' '  Fresh' '  Bounded'
run
status 0
lines 'Bounded: holds' 'Fresh: holds'
