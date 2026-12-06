#!/usr/bin/env bash
# #229: Given a grader that answers pass for each rubric line in each of 3 runs, then eval.sh prints
# "eval: pass <skill>/<scenario> 3/3" and exits 0. Lines of the answer that aren't a grade, and a CR at the end of a
# line, don't change that.
source "$(dirname "$0")/229-lib.sh"

scenario evalmark plain "the agent reads the issue" "the agent asks one question" "the agent writes no code"
run_eval "$SC"
expect_status 0
grep -qx 'eval: pass evalmark/plain 3/3' "$OUT" || fail "no line 'eval: pass evalmark/plain 3/3'"
[ "$(ncalls grader)" = 3 ] || fail "expected 3 grader calls, got $(ncalls grader)"

scenario evalmark chatty "the agent reads the issue" "the agent asks one question"
printf 'Here are my grades.\r\npass 1\r\npass 2\r\n\r\nBoth hold.\r\n' > "$FAKE/grade"
run_eval "$SC"
expect_status 0
grep -qx 'eval: pass evalmark/chatty 3/3' "$OUT" || fail "no line 'eval: pass evalmark/chatty 3/3'"
exit 0
