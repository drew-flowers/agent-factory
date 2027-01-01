#!/usr/bin/env bash
# print-rubric.sh refuses what it can't read: no argument or an empty one is a usage error, exit 2; a name that
# isn't a branch name is exit 2; a branch that origin doesn't have is exit 1. Each prints nothing on standard output,
# and the reason on standard error. A folder named REVIEW.md on the base isn't a rubric: it prints nothing, exit 0.
source "$(dirname "$0")/../lib/factory.sh"
REVIEW_SH="$ROOT/skills/verify-pr/tools/print-rubric.sh"
fx_repo main

# run <expected status> <args>...
run() {
  local want="$1" st=0
  shift
  (cd "$WORK" && bash "$REVIEW_SH" "$@") > "$OUT.stdout" 2> "$OUT.stderr" || st=$?
  cat "$OUT.stdout" "$OUT.stderr" > "$OUT"
  [ "$st" = "$want" ] || fail "print-rubric.sh $*: expected exit $want, got $st"
  [ ! -s "$OUT.stdout" ] || fail "print-rubric.sh $*: printed on standard output"
  if [ "$want" = 0 ]; then
    [ ! -s "$OUT.stderr" ] || fail "print-rubric.sh $*: printed on standard error"
  else
    [ -s "$OUT.stderr" ] || fail "print-rubric.sh $*: gave no reason"
  fi
}

run 2
run 2 ""
run 2 main extra
run 2 "bad..name"
run 1 no-such-branch
fx_on main
mkdir -p "$WORK/REVIEW.md"
echo "not a rubric" > "$WORK/REVIEW.md/rules"
fx_commit main "A folder named REVIEW.md"
run 0 main
exit 0
