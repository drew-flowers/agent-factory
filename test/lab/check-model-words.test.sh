#!/usr/bin/env bash
# A statement of a .cfg file that isn't allowed is refused, also with no space before it, where TLC still reads it.
. "$(dirname "$0")/../acceptance/611-lib.sh"

model clean
for before in '}' '"a"' '"a\" \* "' '>>' ']' '(* c *)' '-' '\*(*'$'\n' '\* c'$'\r'; do
  cfg 'INIT Init' 'NEXT Next' 'INVARIANT Fresh' "CONSTANT S = $before""CONSTRAINT Bounded"
  run
  refused 'the statement CONSTRAINT'
done
