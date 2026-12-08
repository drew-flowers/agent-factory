#!/usr/bin/env bash
# #221: bench/run.sh takes issues, --milestone <M> and --runs <N> as whole numbers above 0, and --variant as the name
# of a file in bench/variants/. For any other value, for both issues and --milestone, or for neither, it exits 1
# and runs nothing. A value with leading zeros is the same number (221-runs.test.sh).
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/221-lib.sh"

b_built 5 40 1 "Body five."
b_variant_t
unset BENCH_PROMPT

# refused <what> <args...>: bench/run.sh exits 1 and runs nothing.
refused() {
  local what="$1"
  shift
  run_bench "$@"
  [ "$STATUS" = 1 ] || fail "$what: exit status $STATUS, not 1"
  expect_nothing_ran
  no_repo_created
}

hostile=("" "0" "00" "-1" "+1" "1.5" "1e3" "abc" " 5" "5 " $'5\n' "$(printf '5\t')" "$(printf '\x1b5')"
  "$(printf '5\xff')" "0x5" "99999999999999999999999")
for v in "${hostile[@]}"; do
  refused "issue '$v'" --repo o/bench --variant t --runs 1 "$v"
  refused "--runs '$v'" --repo o/bench --variant t --runs "$v" 5
  refused "--milestone '$v'" --repo o/bench --variant t --runs 1 --milestone "$v"
done
refused "--runs with no value" --repo o/bench --variant t 5 --runs
refused "--milestone with no value" --repo o/bench --variant t --runs 1 --milestone
refused "no issues" --repo o/bench --variant t --runs 1
refused "issues and --milestone" --repo o/bench --variant t --runs 1 --milestone 1 5
refused "no --variant" --repo o/bench --runs 1 5
refused "--variant with no value" --repo o/bench --runs 1 5 --variant
for v in "" nope "../variants/t" "t.variant" "/t" "." ".." $'t\n' "$(printf 't\xff')"; do
  refused "--variant '$v'" --repo o/bench --variant "$v" --runs 1 5
done
refused "an unknown option" --repo o/bench --variant t --runs 1 --fast 5
exit 0
