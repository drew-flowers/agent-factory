#!/usr/bin/env bash
# #221: Given no --repo, then bench/run.sh prints its usage and exits 1. It never creates a repo.
# Also with --repo but no value, and a value that isn't <owner>/<name>. And no other run creates a repo either: see
# no_repo_created in the other #221 tests.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/221-lib.sh"

b_built 5 40 null "Body five."
b_variant_t

expect_usage() {
  expect_status 1
  grep -qi 'usage' "$OUT" || fail "$1: no usage: $(cat "$OUT")"
  grep -qF -- '--repo' "$OUT" || fail "$1: the usage doesn't name --repo: $(cat "$OUT")"
  expect_nothing_ran
  no_repo_created
}

run_bench --variant t --runs 1 5
expect_usage "no --repo"
run_bench --variant t --runs 1 5 --repo
expect_usage "--repo with no value"
for bad in "" "bench" "o/" "/bench" "o/bench/x" "o bench/x" "o/be nch" "$(printf 'o/ben\tch')" "$(printf 'o/ben\nch')" \
  "$(printf 'o/\x1b[1mbench')" "$(printf 'o/b\xffench')" " o/bench" "o/bench " "-o/bench" "o/.." "o/../x"; do
  run_bench --repo "$bad" --variant t --runs 1 5
  expect_usage "--repo '$bad'"
done
exit 0
