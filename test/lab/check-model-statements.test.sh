#!/usr/bin/env bash
# The statements of a .cfg file that TLC knows and the locked tests of #611 don't list: each one is refused too.
. "$(dirname "$0")/../acceptance/611-lib.sh"

model clean
for s in TYPE TYPE_CONSTRAINT _PERIODIC _RL_REWARD; do
  cfg 'INIT Init' 'NEXT Next' 'INVARIANT Fresh' "$s Bounded"
  run
  refused "$s"
done
