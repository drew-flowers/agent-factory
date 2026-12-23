#!/usr/bin/env bash
# Which operators the runner names, for a path that TLC's coverage doesn't list and for a model that breaks the form
# of docs/specs/model-checks.md. The recordings are of the real TLC 1.7.4.
. "$(dirname "$0")/../acceptance/611-lib.sh"
export REC="$ROOT/test/lab/check-model-paths"

# names <scenario> <cause> <operators>: the runner refuses the model, and names these operators and no other.
names() {
  model "$1"
  run
  refused "$2"
  [ "$(sed -n '1s/^check-model:.*: //p' "$FX/err")" = "$3" ] || fail "expected only the operators $3"
}

# A path that never runs, below a guard in a module that the model extends, and below a \E over an empty set.
names guard 'never run' Jump
names empty 'never run' StepN

# Each way to break the form, and each operator that uses one. Ran breaks it too, but a state has its name.
names broken 'break the form' "Alone, Below, Boxed, Constant, Ended, Foreign, Give, Given, Go, Helped, Infix, \
Joined, Kept, Listed, Local, Mark, Marked, Member, Named, Next, One, Other, Paired, Parens, Return, Tight, Tuple, Twin, Two, go"

# Each operator that breaks the form has a state with its name, so they are named all the same.
names ran 'break the form' 'LoadUser, Next'

# A first state has the name of a path.
names first 'break the form' 'Spec, Start'
grep -qx 'A first state has the name of these paths: Reset' "$FX/err" || fail "the path Reset isn't named"

# No operator is a path.
model none
run
refused 'has no path'

# A model that keeps the form, with path, its prime and the names of paths in places that only look like a break.
model kept
run
status 0
lines 'Small: holds'
