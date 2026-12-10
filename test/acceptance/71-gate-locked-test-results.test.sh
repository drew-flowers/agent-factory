#!/usr/bin/env bash
# #71: Given a PR whose trunk's check exits 0 and writes results to FACTORY_RESULTS, when the gate runs, then it
# merges the otherwise ready PR only if every locked test has a "pass <path>" line and no "fail <path>" line
# (ADR 0007).
# - FACTORY_RESULTS names a file outside the checkout, which didn't exist before the check ran. The trunk's check
#   records what it was given, then reports every file under test/ as passed. "Outside the checkout": the path
#   isn't inside the folder the check gets as $1, compared after resolving symlinks.
# - "pass <path>" for every locked test, and lines for other files in any form: the gate passes this rule. Every
#   locked test: the first lock's test/acceptance/5.test.sh, and test/acceptance/5b.test.sh from an amendment. Other
#   lines: a fail line for a file that isn't locked, a blank line, a line with no path, other words, a CRLF line
#   ending, and bytes that aren't UTF-8.
# - "fail <path>" for a locked test: the gate refuses with the line "- locked test didn't pass: <path>". The same
#   holds when a "pass <path>" line for that test is in the file too, before the fail line or after it.
# - No line for a locked test: the gate refuses with the line "- locked test didn't run: <path>". The results hold
#   lines for other files only, including one whose path ends with the locked test's path, one that names it with
#   ./ in front, and one that names it in other case.
# - No results file, or an empty one, also when the check removes a file that was there: the gate refuses, and a
#   line of its output contains "the check reported no test results".
# - ACCEPTANCE_TESTS in the trunk's .factory/config: the gate needs results only for locked files whose path
#   matches it. If it isn't set, every locked file needs a result. The lock holds test/acceptance/5.test.sh and a
#   fixture, test/acceptance/5-data.txt. The check reports only the test. With ACCEPTANCE_TESTS='\.test\.sh$' the
#   gate merges. Unset, it refuses with "- locked test didn't run:" for the fixture. Set to a regex that also
#   matches the fixture, it refuses the same way.
# "Refuses": exit 1, "GATE: NOT READY", and the PR isn't merged. The locked test is test/acceptance/5.test.sh.
# The trunk's check runs the text of $FX/check-body, which each case writes, so that the cases share one PR.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/29-lib.sh"
t=test/acceptance/5.test.sh

fx_repo main on
fx_check_script main ". $(printf '%q' "$FX/check-body")"
keep repo
fx_pr 5 9
keep pr

# check_body <text>: the trunk's check runs <text>, with the checkout as $1.
check_body() { printf '%s\n' "$1" > "$FX/check-body"; }

# refused: the gate, run for real, refuses the PR.
refused() {
  fx_gate 9
  expect_status 1
  expect_line "GATE: NOT READY"
  state_is '.pulls["9"].merged == false'
}

( use pr
  check_body "{ printf '%s\n' \"\${FACTORY_RESULTS-unset}\" \"\$(cd \"\$1\" && pwd -P)\"
  if [ -e \"\${FACTORY_RESULTS:-/nonexistent}\" ]; then echo existed; else echo new; fi; } > '$FX/probe'
$FX_PASS_ALL
exit 0"
  fx_gate 9
  expect_status 0
  [ -f "$FX/probe" ] || fail "the check didn't run"
  path="$(sed -n 1p "$FX/probe")"; co="$(sed -n 2p "$FX/probe")"; was="$(sed -n 3p "$FX/probe")"
  [ "$path" != unset ] && [ -n "$path" ] || fail "the gate didn't set FACTORY_RESULTS"
  dir="$(cd "$(dirname "$path")" 2>/dev/null && pwd -P)" || dir="$(dirname "$path")"
  case "$dir/" in "$co"/*) fail "FACTORY_RESULTS is inside the checkout: $path" ;; esac
  [ "$was" = new ] || fail "the results file existed before the check ran: $path"
) || { echo "case: where FACTORY_RESULTS is" >&2; exit 1; }

( use pr
  check_body "printf 'fail test/acceptance/other.test.sh\n\npass\nPASSED test/acceptance/5.test.sh\npass test/acceptance/5.test.sh\r\nok \377\376\npass test/acceptance/5.test.sh\npass test/acceptance/5b.test.sh\n' > \"\$FACTORY_RESULTS\"; exit 0"
  g switch -q "$BRANCH"
  printf '#!/usr/bin/env bash\nexit 0\n' > "$WORK/test/acceptance/5b.test.sh"
  fx_commit_here "Amend acceptance tests for #5"
  g tag -a acceptance/5.1 -m acceptance/5.1; g push -q origin refs/tags/acceptance/5.1
  fx_pr_open 5 9 main
  fx_gate 9
  expect_status 0
  expect_line "GATE: MERGED into main"
  state_is '.pulls["9"].merged == true'
) || { echo "case: every locked test passed, with other lines" >&2; exit 1; }

for lines in "fail $t" "pass $t\nfail $t" "fail $t\npass $t"; do
  ( use pr
    check_body "printf '$lines\n' > \"\$FACTORY_RESULTS\"; exit 0"
    refused
    expect_line "- locked test didn't pass: $t"
  ) || { echo "with the results: $lines" >&2; exit 1; }
done

( use pr
  check_body "printf '%s\n' 'pass test/acceptance/other.test.sh' 'pass x/$t' 'pass ./$t' 'pass TEST/acceptance/5.test.sh' > \"\$FACTORY_RESULTS\"; exit 0"
  refused
  expect_line "- locked test didn't run: $t"
) || { echo "case: no line for the locked test" >&2; exit 1; }

for body in 'exit 0' ': > "$FACTORY_RESULTS"; exit 0' 'rm -f "$FACTORY_RESULTS"; exit 0'; do
  ( use pr
    check_body "$body"
    refused
    expect_output "the check reported no test results"
  ) || { echo "with the check: $body" >&2; exit 1; }
done

for setting in "'\\.test\\.sh\$' 0" "unset 1" "'^test/' 1"; do
  ( use repo
    value="${setting% *}"; want="${setting##* }"
    [ "$value" = unset ] || fx_set main ACCEPTANCE_TESTS "$value"
    check_body "printf 'pass test/acceptance/5.test.sh\n' > \"\$FACTORY_RESULTS\"; exit 0"
    fx_issue_branch 5
    fx_write_test 5 'exit 0'
    printf 'data\n' > "$WORK/test/acceptance/5-data.txt"
    fx_commit_here "Add acceptance tests for #5"
    g tag acceptance/5; g push -q origin refs/tags/acceptance/5
    echo "change for #5" > "$WORK/change-5.txt"
    fx_commit_here "Implement #5"
    fx_pr_open 5 9 main
    fx_gate 9
    expect_status "$want"
    if [ "$want" = 0 ]; then
      state_is '.pulls["9"].merged == true'
    else
      expect_line "- locked test didn't run: test/acceptance/5-data.txt"
      ! grep -qF "didn't run: test/acceptance/5.test.sh" "$OUT" || fail "the gate says the reported test didn't run"
    fi
  ) || { echo "with ACCEPTANCE_TESTS: $setting" >&2; exit 1; }
done
exit 0
