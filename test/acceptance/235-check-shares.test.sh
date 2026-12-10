#!/usr/bin/env bash
# #235: Given FACTORY_CHECK_SHARD, when .factory/check.sh . runs, then:
# - with 2/3 and 7 test files, it runs only the 2nd and the 5th test in sorted order. The results file has a line for
#   each of those two tests, and none for the others. The 7 tests are in folders, so the sorted order is of their
#   paths from the checkout's root, not their names.
# - unset or empty, the check runs every step and every test, as it does today.
# - with more shares than tests, such as 5/5 with 3 tests, that share runs no test, prints that it has none, and
#   exits 0. "Prints that it has none": a line of the output says "no test" or "no tests", in any case.
# - the 3 shares 1/3, 2/3 and 3/3 of the same checkout together run each test exactly once. "Run": the test ran,
#   and the results file of its share has a line for it. The checkout has from 1 to 11 tests.
# - with 1/<n>, the check also runs the steps that aren't tests: syntax, shellcheck, the ste selftest and the rules.
#   With any other share, it runs none of them. 235-lib.sh says how the test sees each step run. The checkout has 5
#   tests, and n ranges from 1 to 7, so some shares have tests and some have none.
# - with a failing test in share 2, share 2's check fails and names it, and share 1's doesn't. The checkout's
#   scripts are good here, so nothing in share 1 fails. "Names it": the output has the failing test's path, and the
#   results file says "fail <path>". It holds with 2 shares and with 3.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/235-lib.sh"

# fx_share_test <path under the checkout> [exit status]: as 235-lib.sh's, with no mkdir when the folder is there.
fx_share_test() {
  local d="$CO/${1%/*}"
  [ -d "$d" ] || mkdir -p "$d"
  printf '#!/usr/bin/env bash\necho %q >> %q\nexit %s\n' "$1" "$REC/ran" "${2:-0}" > "$CO/$1"
}

# The helpers below read the records of a run with the shell itself, where 235-lib.sh's ran, result_tests and
# steps_ran start sort, grep and cut. Their messages on a failure still use 235-lib.sh's.

# lines_equal <file> <lines>: the file holds the same lines as <lines>, in any order, each as many times. A file
# that isn't there holds none, and so does an empty <lines>.
lines_equal() {
  local wanted=() have=() l i found
  if [ -n "$2" ]; then while IFS= read -r l; do wanted+=("$l"); done <<<"$2"; fi
  if [ -f "$1" ]; then while IFS= read -r l; do have+=("$l"); done < "$1"; fi
  [ "${#wanted[@]}" = "${#have[@]}" ] || return 1
  for l in ${wanted[@]+"${wanted[@]}"}; do
    found=""
    for i in "${!have[@]}"; do
      if [ "${have[$i]}" = "$l" ]; then unset "have[$i]"; found=1; break; fi
    done
    [ -n "$found" ] || return 1
  done
}

# result_tests_to <file>: add to <file> the tests that the results file of the last run_share has a line for, one
# a line, as result_tests does, but not sorted.
result_tests_to() {
  local l re='^(pass|fail) test/'
  [ -f "$FX/results" ] || return 0
  while IFS= read -r l; do
    if [[ "$l" =~ $re ]]; then printf '%s\n' "${l#* }" >> "$1"; fi
  done < "$FX/results"
}

# results_equal <lines>: the results file of the last run_share has a line for each of <lines>, and for no other
# test.
results_equal() {
  : > "$FX/result-tests"
  result_tests_to "$FX/result-tests"
  lines_equal "$FX/result-tests" "$1"
}

# steps_ran: as 235-lib.sh's, from the records read by the shell.
steps_ran() {
  local l rule="" sc="" ste="" syntax="" other=()
  while IFS= read -r l; do
    case "$l" in
      rule) rule=1 ;; shellcheck) sc=1 ;; ste) ste=1 ;; syntax) syntax=1 ;;
      *) other+=("$l") ;;
    esac
  done < "$REC/steps"
  if [ -f "$FX/results" ]; then
    while IFS= read -r l; do [ "$l" != "fail syntax" ] || syntax=1; done < "$FX/results"
  fi
  [ -z "$rule" ] || echo rule
  [ -z "$sc" ] || echo shellcheck
  [ -z "$ste" ] || echo ste
  [ -z "$syntax" ] || echo syntax
  [ ${#other[@]} = 0 ] || printf '%s\n' "${other[@]}"
}

# fresh_tests: remove the checkout's tests, for the next case.
fresh_tests() { rm -rf "$CO/test" && mkdir -p "$CO/test" || fail "can't clear the checkout's tests"; }

# expect_steps_share <k> <n>: with 5 tests and a script with bad syntax, share <k>/<n> ran each step that isn't a
# test if <k> is 1, and none of them if not.
expect_steps_share() {
  if [ "$1" = 1 ]; then
    expect_all_steps "1/$2"
    [ "$STATUS" != 0 ] || fail "with FACTORY_CHECK_SHARD=1/$2 and a script with bad syntax, the check passed"
  else
    expect_no_steps "$1/$2"
    expect_status 0
  fi
}

# The k-th test, then every n-th.
for t in test/a/1.test.sh test/a/2.test.sh test/a/3.test.sh test/b/0.test.sh test/b/4.test.sh test/c.test.sh \
  test/d.test.sh; do
  fx_share_test "$t"
done
run_share 2/3
want="$(printf '%s\n' test/a/2.test.sh test/b/4.test.sh)"
lines_equal "$REC/ran" "$want" || fail "with FACTORY_CHECK_SHARD=2/3, expected these tests to run:
$want
but these ran:
$(ran)"
results_equal "$want" || fail "with FACTORY_CHECK_SHARD=2/3, expected the results file to have a line for:
$want
but it has:
$(result_tests)"
grep -qxF 'pass test/a/2.test.sh' "$FX/results" || fail "the results file has no line: pass test/a/2.test.sh"
grep -qxF 'pass test/b/4.test.sh' "$FX/results" || fail "the results file has no line: pass test/b/4.test.sh"

# No share: everything.
fresh_tests
fx_share_tests 7
all="$(cd "$CO" && find test -name '*.test.sh' | LC_ALL=C sort)"
for share in unset ""; do
  run_share "$share"
  expect_all_steps "'$share'"
  lines_equal "$REC/ran" "$all" || fail "with FACTORY_CHECK_SHARD '$share', expected every test to run once, but these ran:
$(ran)"
  results_equal "$all" || fail "with FACTORY_CHECK_SHARD '$share', the results file has lines for:
$(result_tests)"
done

# A share with no tests.
fresh_tests
fx_share_tests 3
for share in 4/4 4/5 5/5 7/9 9/9 99/100; do
  run_share "$share"
  expect_status 0
  lines_equal "$REC/ran" "" || fail "with FACTORY_CHECK_SHARD=$share and 3 tests, these tests ran: $(ran)"
  results_equal "" || fail "with FACTORY_CHECK_SHARD=$share and 3 tests, the results file has: $(result_tests)"
  grep -qiE '(^|[^[:alnum:]])no tests?([^[:alnum:]]|$)' "$OUT" \
    || fail "with FACTORY_CHECK_SHARD=$share and 3 tests, the output doesn't say that the share has no test"
done

# The 3 shares cover each test once. Each count adds one test to the tests of the count before.
fresh_tests
for count in 1 2 3 4 5 6 7 8 9 10 11; do
  fx_share_test "$(printf 'test/t%02d.test.sh' "$count")"
  all="$(cd "$CO" && find test -name '*.test.sh' | LC_ALL=C sort)"
  : > "$FX/ran-all"; : > "$FX/results-all"
  for k in 1 2 3; do
    run_share "$k/3"
    while IFS= read -r l; do printf '%s\n' "$l" >> "$FX/ran-all"; done < "$REC/ran"
    result_tests_to "$FX/results-all"
    # With 5 tests, these runs are also the steps' runs of 3 shares, below.
    [ "$count" != 5 ] || expect_steps_share "$k" 3
  done
  lines_equal "$FX/ran-all" "$all" || fail "with $count tests, the 3 shares together ran:
$(LC_ALL=C sort "$FX/ran-all")
not each of these once:
$all"
  lines_equal "$FX/results-all" "$all" || fail "with $count tests, the results files of the 3 shares together have lines for:
$(LC_ALL=C sort "$FX/results-all")
not one for each of these:
$all"
done

# The steps that aren't tests run in share 1 only.
fresh_tests
fx_share_tests 5
for n in 1 2 4 5 6 7; do
  for ((k = 1; k <= n; k++)); do
    run_share "$k/$n"
    expect_steps_share "$k" "$n"
  done
done

# A failing test fails only its share.
rm -f "$CO/bin/broken.sh"
fresh_tests
fx_share_tests 4
for n in 2 3; do
  fx_share_test test/t02.test.sh 1
  run_share "2/$n"
  expect_status 1
  expect_output test/t02.test.sh
  grep -qxF 'fail test/t02.test.sh' "$FX/results" \
    || fail "with FACTORY_CHECK_SHARD=2/$n, the results file has no line: fail test/t02.test.sh"
  run_share "1/$n"
  expect_status 0
  if grep -qF t02 "$FX/results"; then fail "with FACTORY_CHECK_SHARD=1/$n, the results file names test/t02.test.sh"; fi
  fx_share_test test/t02.test.sh 0
done
exit 0
