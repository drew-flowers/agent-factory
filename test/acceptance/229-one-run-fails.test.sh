#!/usr/bin/env bash
# #229: Given a grader that answers "fail 2: <reason>" in one run of 3, then eval.sh prints
# "eval: fail <skill>/<scenario> 2/3", then the failed line and the reason, and exits 1.
source "$(dirname "$0")/229-lib.sh"

scenario evalmark s1 "the agent reads the issue" "the agent asks before it pushes" "the agent writes no code"
printf 'pass 1\nfail 2: it pushed to the trunk without asking\npass 3\n' > "$FAKE/grade.2"
run_eval "$SC"
expect_status 1
[ "$(ncalls grader)" = 3 ] || fail "expected 3 grader calls, got $(ncalls grader)"
at="$(grep -nx 'eval: fail evalmark/s1 2/3' "$OUT" | head -n 1 | cut -d: -f1)"
[ -n "$at" ] || fail "no line 'eval: fail evalmark/s1 2/3'"
rest="$(tail -n "+$((at + 1))" "$OUT")"
line="$(printf '%s\n' "$rest" | grep -n 'the agent asks before it pushes' | head -n 1 | cut -d: -f1)"
[ -n "$line" ] || fail "the failed rubric line doesn't follow the eval line"
printf '%s\n' "$rest" | tail -n "+$line" | grep -q 'it pushed to the trunk without asking' \
  || fail "the grader's reason doesn't follow the failed line"
! printf '%s\n' "$rest" | grep -q -e 'the agent reads the issue' -e 'the agent writes no code' \
  || fail "lines that passed are listed as failed"
exit 0
