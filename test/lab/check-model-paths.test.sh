#!/usr/bin/env bash
# The paths that TLC's coverage doesn't list, below a guard or a \E over an empty set, in the module that the runner
# gets and in one that it extends, and by each form in which a path gives its name to path. The recordings are of the
# real TLC 1.7.4.
. "$(dirname "$0")/../acceptance/611-lib.sh"
export REC="$ROOT/test/lab/check-model-paths"

# never <scenario> <module> <paths>: the runner names these paths, and no other, as paths that never run.
never() {
  model "$1"
  MODEL="$MODEL_DIR/$2.tla"
  run
  refused 'never run'
  grep -qx "check-model: these paths of $MODEL never run: $3" "$FX/err" || fail "expected only the paths $3"
}
never guard Guard Jump
never empty Empty StepN
never helper Helper Jump
# Joined is the one name that isn't in the text. TLC's coverage lists it.
never forms Forms "Braces FromConfig FromList Infix Joined Local Member Nested Parameter Primed Record Renamed \
Renaming Return Space Sum"

# A name that the text doesn't hold: joined, cut out of a string, the name of a field, or given to a helper that
# has the guard. Step and Go are in paths that ran.
model computed
run
refused 'can be paths that never run: Check Choose Cut Joined LoadUser'
! grep -qE 'Step|Go' "$FX/err" || fail "a path that ran, or a part of one, is named"

# A joined name again: Tight has no space around /\, and Tuple ends in >>, right before the next definition.
model symbols
run
refused 'can be paths that never run: Tight Tuple'

# An operator that isn't a path, but has its own name as a string, is no path that never runs.
model ran
run
status 0
lines 'Small: holds'

# Each path runs: one whose name is joined, one in two parts, and each with a helper that only reads path.
model live
run
status 0
lines 'Small: holds'
