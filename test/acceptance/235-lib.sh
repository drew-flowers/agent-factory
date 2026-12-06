# shellcheck shell=bash
# shellcheck disable=SC2034 # STATUS is read by expect_status, from test/lib/factory.sh.
# For the #235 tests: a throwaway checkout whose tests and steps that aren't tests record that they ran, and a way
# to run .factory/check.sh on it with FACTORY_CHECK_SHARD. Source test/lib/factory.sh first.
# What each step that isn't a test does is seen from outside the check:
# - syntax: the checkout holds bin/broken.sh, which bash -n rejects, so a run of the syntax step fails, and the
#   results file says "fail syntax";
# - shellcheck: a fake shellcheck, first on PATH, records each run in $REC/steps as "shellcheck";
# - the ste selftest: the checkout's skills/ste/tools/ste-lint.py is a fake that records "ste" there;
# - the rules: the checkout's one rule, .factory/rules/rec, records "rule" there.
# Each test records its path, from the checkout's root, in $REC/ran when it runs.
CHECK="$ROOT/.factory/check.sh"
CO="$FX/checkout"
REC="$FX/rec"
mkdir -p "$CO/skills/ste/tools" "$CO/test" "$CO/bin" "$CO/.factory/rules" "$REC" "$FX/fakebin"
printf 'if then fi (\n' > "$CO/bin/broken.sh"
printf '#!/usr/bin/env bash\necho shellcheck >> %q\nexit 0\n' "$REC/steps" > "$FX/fakebin/shellcheck"
printf 'import sys\nopen(%s, "a").write("ste\\n")\nsys.exit(0)\n' "'$REC/steps'" > "$CO/skills/ste/tools/ste-lint.py"
printf '#!/usr/bin/env bash\necho rule >> %q\nexit 0\n' "$REC/steps" > "$CO/.factory/rules/rec"
chmod +x "$FX/fakebin/shellcheck" "$CO/.factory/rules/rec"

# fx_share_test <path under the checkout> [exit status]: write a test that records its path in $REC/ran, then
# exits with the status, 0 by default.
fx_share_test() {
  mkdir -p "$(dirname "$CO/$1")"
  printf '#!/usr/bin/env bash\necho %q >> %q\nexit %s\n' "$1" "$REC/ran" "${2:-0}" > "$CO/$1"
}

# fx_share_tests <count>: write passing tests test/t01.test.sh to test/t<count>.test.sh, numbered with two digits,
# so their sorted order is their number's order.
fx_share_tests() {
  local i
  for ((i = 1; i <= $1; i++)); do fx_share_test "$(printf 'test/t%02d.test.sh' "$i")"; done
}

# run_share <FACTORY_CHECK_SHARD, or "unset">: run the check on the checkout with that share and a results file,
# $FX/results. The output is in $OUT, the exit status in $STATUS. Clears the records first.
run_share() {
  : > "$REC/ran"; : > "$REC/steps"; rm -f "$FX/results"
  STATUS=0
  if [ "$1" = unset ]; then
    (unset FACTORY_CHECK_SHARD; PATH="$FX/fakebin:$PATH" FACTORY_RESULTS="$FX/results" bash "$CHECK" "$CO") \
      > "$OUT" 2>&1 || STATUS=$?
  else
    (export FACTORY_CHECK_SHARD="$1"; PATH="$FX/fakebin:$PATH" FACTORY_RESULTS="$FX/results" bash "$CHECK" "$CO") \
      > "$OUT" 2>&1 || STATUS=$?
  fi
}

# ran: the tests that ran in the last run_share, one a line, sorted.
ran() { LC_ALL=C sort "$REC/ran"; }

# result_tests: the tests the results file of the last run_share has a line for, one a line, sorted.
result_tests() { [ -f "$FX/results" ] && grep -E '^(pass|fail) test/' "$FX/results" | cut -d' ' -f2- | LC_ALL=C sort; }

# steps_ran: which steps that aren't tests ran in the last run_share, sorted, one a line, from: rule, shellcheck,
# ste, syntax.
steps_ran() {
  { sort -u "$REC/steps"; [ -f "$FX/results" ] && grep -qxF 'fail syntax' "$FX/results" && echo syntax; } \
    | LC_ALL=C sort
}

# expect_all_steps / expect_no_steps: the last run_share ran each step that isn't a test, or none of them.
expect_all_steps() {
  local got
  got="$(steps_ran | tr '\n' ' ')"
  [ "$got" = "rule shellcheck ste syntax " ] || fail "with FACTORY_CHECK_SHARD=$1, expected each step that isn't a test to run, but these ran: $got"
}
expect_no_steps() {
  local got
  got="$(steps_ran | tr '\n' ' ')"
  [ -z "$got" ] || fail "with FACTORY_CHECK_SHARD=$1, expected no step that isn't a test to run, but these ran: $got"
}
