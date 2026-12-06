#!/usr/bin/env bash
# #229: Given a grader's answer that misses a rubric line, or covers one twice, then eval.sh exits 2 and says why.
source "$(dirname "$0")/229-lib.sh"

scenario evalmark s1 "the agent reads the issue" "the agent asks one question" "the agent writes no code"

# bad <what the answer does> <answer> <rubric line the message names>: the grader answers <answer> in every run.
bad() {
  printf '%b' "$2" > "$FAKE/grade"
  run_eval --runs 1 "$SC"
  [ "$STATUS" = 2 ] || fail "a grader's answer that $1 gave exit $STATUS, not 2"
  grep -qi "line $3" "$OUT" || fail "a grader's answer that $1: the output doesn't say which line, $3"
  grep -q 'evalmark/s1' "$OUT" || fail "a grader's answer that $1: the output doesn't name the scenario"
}

bad "misses line 2" 'pass 1\npass 3\n' 2
bad "misses the last line" 'pass 1\nfail 2: no question\n' 3
bad "is empty" '' 1
bad "covers line 2 twice with pass" 'pass 1\npass 2\npass 2\npass 3\n' 2
bad "covers line 2 with a pass and a fail" 'pass 1\nfail 2: asked two\npass 2\npass 3\n' 2
bad "covers line 3 twice with fail" 'pass 1\npass 2\nfail 3: wrote code\nfail 3: wrote code\n' 3
exit 0
