# shellcheck shell=bash
# shellcheck disable=SC2034 # STATUS is read by expect_status, from test/lib/factory.sh.
# For the #173 tests: a throwaway checkout with this repo's ste-lint and one passing test, rules to put in its
# .factory/rules/, and a way to run a check on it. Source test/lib/factory.sh first.
CHECK="$ROOT/.factory/check.sh"
TEMPLATE="$ROOT/skills/shape/templates/check.sh"
# A space in the path, so a rule that gets the checkout's path gets it whole.
CO="$FX/the checkout"
RESULTS="$FX/results"
mkdir -p "$CO/skills/ste/tools" "$CO/test"
cp "$ROOT/skills/ste/tools/"* "$CO/skills/ste/tools/"
printf '#!/usr/bin/env bash\nexit 0\n' > "$CO/test/t.test.sh"

# fx_rule <name> <body> [mode]: write .factory/rules/<name>, a bash script with <body>, with mode <mode>, 755 if
# not given.
fx_rule() {
  mkdir -p "$CO/.factory/rules"
  printf '#!/usr/bin/env bash\n%s\n' "$2" > "$CO/.factory/rules/$1"
  chmod "${3:-755}" "$CO/.factory/rules/$1"
}

# run_check [script]: run the check, or <script>, on the checkout with FACTORY_RESULTS set to $RESULTS, from
# $FX. Its output is in $OUT and its exit status in $STATUS.
run_check() {
  STATUS=0
  rm -f "$RESULTS"
  (cd "$FX" && FACTORY_RESULTS="$RESULTS" bash "${1:-$CHECK}" "$CO") > "$OUT" 2>&1 || STATUS=$?
}

# expect_result_line <line>: the results file has <line>.
expect_result_line() {
  [ -f "$RESULTS" ] || fail "the check wrote no results file"
  grep -qxF -- "$1" "$RESULTS" || fail "the results file has no line \"$1\":
$(cat "$RESULTS")"
}

# expect_no_rule_fail: the results file exists and has no "fail rule:" line.
expect_no_rule_fail() {
  [ -f "$RESULTS" ] || fail "the check wrote no results file"
  ! grep -q '^fail rule:' "$RESULTS" || fail "the results file has a fail rule: line:
$(cat "$RESULTS")"
}
