#!/usr/bin/env bash
# Which paths and definitions the runner names, for a path that TLC's coverage doesn't list and for a model that breaks
# the form of docs/specs/model-checks.md. The recordings are of the real TLC 1.7.4.
. "$(dirname "$0")/../acceptance/611-lib.sh"
export REC="$ROOT/test/lab/check-model-paths"

# names <scenario> <cause> <names>: the runner refuses the model, and names these and no other.
names() {
  model "$1"
  run
  refused "$2"
  [ "$(sed -n '1s/^check-model:.*: //p' "$FX/err")" = "$3" ] || fail "expected only the names $3"
}

# A path that never runs, below a guard and below a \E over an empty set.
names guard 'never run' Jump
names empty 'never run' StepN

# Each place of path and of the mark ' that breaks the form, and each definition that uses one. Ran breaks it too, but
# a state has its name.
names broken 'break the form' "++, Added, Alone, Below, Copied, Deeper, Doubled, Ended, Foreign, Go, Helped, \
INSTANCE of Broken, Joined, Kept, Lettered, Local, Logged, Longer, Member, Next, Parens, Record, Return, Reversed, \
Spec, THEOREM of Broken, Tight, Tuple, Turned, VARIABLES of Base, \\prec"

# Each definition that breaks the form has a state with its name, so they are named all the same.
names ran 'break the form' 'LoadUser, Next'

# A first state has the name of a path.
names first 'break the form' 'Spec, Start'
grep -qx 'A first state has the name of these paths: Reset' "$FX/err" || fail "the path Reset isn't named"

# No definition is a path.
model none
run
refused 'has no path'

# A model that keeps the form, with path in each place of the closed list, and in comments and strings.
model kept
run
status 0
lines 'Small: holds'
grep -qx 'Known: holds' "$FX/out" || fail "the promise Known isn't said to hold"
