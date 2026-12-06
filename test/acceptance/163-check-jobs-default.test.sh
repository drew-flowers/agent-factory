#!/usr/bin/env bash
# shellcheck disable=SC2034 # expect_status, from the sourced library, reads STATUS.
# #163: Given no FACTORY_CHECK_JOBS, then the check runs as many tests at once as the machine has CPUs, on Linux and
# on macOS. The checkout has two more tests than the machine has CPUs. An empty FACTORY_CHECK_JOBS is no value.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/163-lib.sh"
n="$(cpus)"
[[ "$n" =~ ^[0-9]+$ ]] && [ "$n" -gt 0 ] || fail "can't tell how many CPUs the machine has: $n"
for i in $(seq 1 $((n + 2))); do fx_rec_test "test/t$i.test.sh" 3 0; done
for jobs in unset ""; do
  run_check "$jobs"
  expect_status 0
  m="$(max_running)"
  [ "$m" = "$n" ] || fail "with FACTORY_CHECK_JOBS ${jobs:-empty}, at most $m tests ran at once, not the machine's $n CPUs"
done
exit 0
