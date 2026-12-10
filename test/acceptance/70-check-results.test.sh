#!/usr/bin/env bash
# shellcheck disable=SC2034 # expect_status, from the sourced library, reads STATUS.
# #70, #82: The results file of .factory/check.sh, on a throwaway checkout with this repo's check.
# #70: Given FACTORY_RESULTS naming a new file, when .factory/check.sh runs on a checkout, then that file has a line
# for each *.test.sh file under test/. The line is "pass <path>" if the test exited 0, and "fail <path>" if not.
# <path> is relative to the checkout root, such as test/acceptance/5.test.sh.
# Given a checkout where one test fails, then the file has "fail <path>" for that test, "pass <path>" for the
# others, and the check exits 1.
# The checkout has tests in several folders, one with a space in its name, and a file under test/ that isn't a
# *.test.sh. "A line for each": exactly those lines, in any order.
# #70: Given FACTORY_RESULTS unset, when .factory/check.sh runs, then it creates no results file in the checkout,
# and its exit status is the same as before this change.
# "No results file": no file appears in the checkout. "The same exit status": 0 when every test passes, 1 when one
# fails, as before.
# #82: Given FACTORY_RESULTS naming a new file, and a checkout with a shell script that fails `bash -n`, when
# .factory/check.sh runs, then the file has the line "fail syntax".
# Given the same, with a shell script that shellcheck warns about, then the file has the line "fail shellcheck".
# Given a checkout where every step passes, then the file has no line that starts with "fail".
# The #82 checkout has one passing test. The ste-lint step is a stub in each case, and so is shellcheck in the #70
# cases.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/319-lib.sh"
CHECK="$ROOT/.factory/check.sh"
co="$FX/checkout"
results="$FX/results"
REAL_PATH="$PATH"
stub_shellcheck

# new_checkout <exit of test/acceptance/2.test.sh, or none>: a new checkout at $co with test/acceptance/1.test.sh,
# which passes, and a stub ste-lint. With an exit, also test/acceptance/2.test.sh, which exits with it.
new_checkout() {
  rm -rf "$co"
  mkdir -p "$co/test/acceptance"
  stub_ste_lint "$co"
  printf '#!/usr/bin/env bash\nexit 0\n' > "$co/test/acceptance/1.test.sh"
  [ "$1" = none ] || printf '#!/usr/bin/env bash\nexit %s\n' "$1" > "$co/test/acceptance/2.test.sh"
}

# run_on [results file]: run the check on $co, with FACTORY_RESULTS set to the file, or unset with none.
run_on() {
  STATUS=0
  rm -f "$results"
  if [ "$#" = 0 ]; then
    (unset FACTORY_RESULTS; bash "$CHECK" "$co") > "$OUT" 2>&1 || STATUS=$?
  else
    FACTORY_RESULTS="$1" bash "$CHECK" "$co" > "$OUT" 2>&1 || STATUS=$?
  fi
}

# A line for each test.
for second in 0 1; do
  new_checkout "$second"
  mkdir -p "$co/test/a b" "$co/test/lib"
  printf '#!/usr/bin/env bash\nexit 0\n' > "$co/test/a b/3.test.sh"
  printf '#!/usr/bin/env bash\n# a helper, not a test\n' > "$co/test/lib/helper.sh"
  run_on "$results"
  [ -f "$results" ] || fail "with test 2 exiting $second, the check wrote no results file"
  if [ "$second" = 0 ]; then mark=pass; expect_status 0; else mark=fail; expect_status 1; fi
  want="$(printf '%s\n' "pass test/acceptance/1.test.sh" "$mark test/acceptance/2.test.sh" "pass test/a b/3.test.sh" | sort)"
  got="$(sort "$results")"
  [ "$got" = "$want" ] || fail "with test 2 exiting $second, the results file isn't what the tests did:
$(diff <(echo "$want") <(echo "$got"))"
done

# No results file without FACTORY_RESULTS.
for code in 0 1; do
  new_checkout "$code"
  before="$(cd "$co" && find . -type f | sort)"
  run_on
  expect_status "$code"
  after="$(cd "$co" && find . -type f -not -name '*.pyc' | sort)"
  [ "$after" = "$before" ] || fail "with test 2 exiting $code, the check left files in the checkout:
$(diff <(echo "$before") <(echo "$after"))"
done

# fail <step>, with the real shellcheck.
PATH="$REAL_PATH"
# step_case <name> <script body or empty> <line that must be in the results, or empty for "no fail line">
step_case() {
  new_checkout none
  [ -z "$2" ] || printf '%s\n' "$2" > "$co/bad.sh"
  run_on "$results"
  [ -f "$results" ] || fail "in the case $1, the check wrote no results file"
  if [ -n "$3" ]; then
    expect_status 1
    grep -qxF "$3" "$results" || fail "in the case $1, the results file has no line \"$3\":
$(cat "$results")"
  else
    expect_status 0
    ! grep -q '^fail' "$results" || fail "in the case $1, the results file has a fail line when every step passed:
$(cat "$results")"
  fi
}
step_case "a script that fails bash -n" $'#!/usr/bin/env bash\nif then fi (' "fail syntax"
# SC2034, an unused variable, is a warning, and bash -n accepts the script.
step_case "a script shellcheck warns about" $'#!/usr/bin/env bash\nunused=1' "fail shellcheck"
step_case "every step passes" "" ""
exit 0
