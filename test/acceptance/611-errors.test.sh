#!/usr/bin/env bash
# #611: each state in which the runner can't say that a promise holds: exit 2, with the cause on stderr.
. "$(dirname "$0")/611-lib.sh"

model parse
run
refused 'Parse Error'

# A search that ends before it is complete: TLC is killed after it printed a part of its output.
model clean
cp "$REC"/clean/*.out "$FX/"
awk '/left on queue/ { exit } { print }' "$REC/clean/whole.out" > "$FX/whole.out"
export FAKE_TLC="$FX"
run
refused

# Each statement that isn't allowed, named.
model clean
for s in CONSTRAINT CONSTRAINTS ACTION_CONSTRAINT ACTION_CONSTRAINTS VIEW PROPERTY PROPERTIES SYMMETRY \
  CHECK_DEADLOCK POSTCONDITION ALIAS; do
  cfg 'INIT Init' 'NEXT Next' 'INVARIANT Fresh' "$s Bounded"
  run
  refused "$s"
done

# A .cfg file that can't be read to its end as TLC would read it.
model clean
printf 'INIT Init\nNEXT Next\nINVARIANT Fresh\n\0CONSTRAINT Bounded\n' > "${MODEL%.tla}.cfg"
run
refused NUL
cfg 'INIT Init' 'NEXT Next' 'INVARIANT Fresh' '(* CONSTRAINT Bounded'
run
refused "doesn't end"

# An argument that isn't a model.
for arg in '' Cache Cache.cfg; do
  run "$arg"
  refused usage
done

# No first state. TLC exits 0 for it.
model nofirst
[ ! -f "$REC/nofirst/whole.rc" ] || fail "the fixture"
run
refused 'first state'

# Each path that never runs, named.
model unused
run
refused Shrink Reset
! grep -q 'Grow' "$FX/err" || fail "a path that ran is named"

# A path that never runs, whose name is joined from parts, so that the text doesn't hold it. The runner names each
# operator that can be such a path. LoadUser ran, and its name is joined too.
model joined
run
refused DropUser Do
! grep -q 'LoadUser' "$FX/err" || fail "a path that ran is named"

# No memory, and a promise that TLC can't evaluate.
model memory
run
refused 'OutOfMemoryError'
model evalerr
run
refused 'should be an integer'

# A file that isn't there, and a .cfg file that names no promise.
model clean
rm "$MODEL"
run
refused "${MODEL##*/}"
model clean
rm "${MODEL%.tla}.cfg"
run
refused 'Cache.cfg'
for body in '' 'INIT Init' '\* INVARIANT Fresh'; do
  cfg "$body"
  run
  refused 'promise'
done
cfg 'INIT Init' 'NEXT Next' 'INVARIANT'
run
refused 'promise'

# No java on PATH.
model clean
mkdir "$FX/nojava"
IFS=: read -r -a dirs <<<"$PATH"
for d in "${dirs[@]}"; do
  [ -d "$d" ] || continue
  for f in "$d"/*; do
    [ -e "$FX/nojava/${f##*/}" ] || [ "${f##*/}" = java ] || ln -s "$f" "$FX/nojava/${f##*/}"
  done
done
PATH="$FX/nojava" run
refused 'java'
