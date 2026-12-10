#!/usr/bin/env bash
# shellcheck disable=SC2034 # expect_status, from the sourced library, reads STATUS.
# #173: The check runs the rules in .factory/rules/. Given each case below, when the check template that ships,
# skills/shape/templates/check.sh, runs on a checkout, then:
# - .factory/rules/a.sh, an executable that prints `x.sh:1: bad: do y` and exits 1: its output has the line
#   `a.sh: x.sh:1: bad: do y`, and with FACTORY_RESULTS set to a file, the file has the line `fail rule:a.sh`.
#   Each line that the rule prints has the name before it, a last line with no newline too.
# - a rule that exits 2: the check prints that the rule broke with its exit code, and writes `fail rule:<name>`.
#   Any exit but 0 and 1 means the rule broke, so 3 does too.
# - a rule that prints its first argument: the rule prints the checkout's path. The check runs from another folder,
#   and the checkout's path has a space in it.
# - a file in .factory/rules/ that isn't executable: the check doesn't run it.
# - rules b.sh and a.sh: the check runs a.sh first, and its lines come first in the output. b.sh is written first,
#   and is the older file.
# - a rule that prints nothing and exits 0: the results file has no `fail rule:` line for it.
# - no .factory/rules/ folder: the results file has no fail line.
# And this repo's .factory/check.sh, with its shellcheck and ste-lint steps as stubs, fails because of a rule that
# exits 1, 2 or 3, and not because of a rule that exits 0 or isn't executable. With no rules folder it runs as before:
# it passes, writes the test's result, and writes no fail line.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/173-lib.sh"
source "$(dirname "$0")/319-lib.sh"
stub_shellcheck
stub_ste_lint "$CO"
ran="$FX/ran"

# fresh_rules: remove the checkout's rules, and the record of which rules ran.
fresh_rules() { rm -rf "$CO/.factory/rules" "$ran"; }

# A rule with a finding.
fx_rule a.sh "echo 'x.sh:1: bad: do y'; exit 1"
run_check "$TEMPLATE"
expect_line "a.sh: x.sh:1: bad: do y"
expect_result_line "fail rule:a.sh"
run_check
expect_status 1

# A rule with two findings, the last line with no newline.
fresh_rules
fx_rule a.sh "printf 'x.sh:1: bad: do y\nz.sh:2: worse: do w'; exit 1"
run_check "$TEMPLATE"
expect_line "a.sh: x.sh:1: bad: do y"
expect_line "a.sh: z.sh:2: worse: do w"
run_check
expect_status 1

# A rule that broke.
for rc in 2 3; do
  fresh_rules
  fx_rule a.sh "exit $rc"
  run_check "$TEMPLATE"
  grep -E "a\.sh" "$OUT" | grep -i "broke" | grep -qE "(^|[^0-9])$rc([^0-9]|$)" \
    || fail "no line names a.sh, says that it broke, and gives its exit code $rc"
  expect_result_line "fail rule:a.sh"
  run_check
  expect_status 1
done

# The rule gets the checkout.
fresh_rules
fx_rule a.sh 'printf "%s\n" "$1"; exit 1'
run_check "$TEMPLATE"
p="$(grep '^a\.sh: ' "$OUT" | head -1)"; p="${p#a.sh: }"
[ -n "$p" ] || fail "the rule printed nothing"
case "$p" in /*) ;; *) fail "the rule got a path that isn't absolute: $p" ;; esac
[ "$(cd "$p" 2>/dev/null && pwd -P)" = "$(cd "$CO" && pwd -P)" ] || fail "the rule got $p, not the checkout $CO"

# A file that isn't executable.
fresh_rules
fx_rule c.sh "touch '$ran'; echo 'c.sh:1: bad: do y'; exit 1" 644
run_check "$TEMPLATE"
[ ! -e "$ran" ] || fail "the check ran a file that isn't executable"
expect_no_rule_fail
run_check
[ ! -e "$ran" ] || fail "the check ran a file that isn't executable"
expect_status 0
expect_no_rule_fail

# Name order.
fresh_rules
fx_rule b.sh "echo b >> '$ran'; echo 'b.sh:1: from b: do b'; exit 1"
touch -t 200001010000 "$CO/.factory/rules/b.sh" || fail "can't make b.sh the older file"
fx_rule a.sh "echo a >> '$ran'; echo 'a.sh:1: from a: do a'; exit 1"
run_check "$TEMPLATE"
[ "$(tr '\n' ' ' < "$ran")" = "a b " ] || fail "the rules ran in this order, not a.sh then b.sh: $(cat "$ran")"
la="$(grep -nxF "a.sh: a.sh:1: from a: do a" "$OUT" | head -1 | cut -d: -f1)"
lb="$(grep -nxF "b.sh: b.sh:1: from b: do b" "$OUT" | head -1 | cut -d: -f1)"
[ -n "$la" ] && [ -n "$lb" ] || fail "the output doesn't have both rules' lines"
[ "$la" -lt "$lb" ] || fail "b.sh's line comes before a.sh's"
run_check
expect_status 1

# A rule that passes.
fresh_rules
fx_rule a.sh "exit 0"
run_check "$TEMPLATE"
expect_no_rule_fail
run_check
expect_status 0
expect_no_rule_fail
expect_result_line "pass test/t.test.sh"

# No rules folder.
fresh_rules
for check in "$TEMPLATE" "$CHECK"; do
  run_check "$check"
  [ -f "$RESULTS" ] || fail "the check wrote no results file"
  ! grep -q '^fail' "$RESULTS" || fail "the results file has a fail line:
$(cat "$RESULTS")"
done
expect_status 0
expect_line "CHECK PASSED"
expect_result_line "pass test/t.test.sh"
exit 0
