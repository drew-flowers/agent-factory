# shellcheck shell=bash
# shellcheck disable=SC2034 # STATUS is read by expect_status, from test/lib/factory.sh.
# For the #163 tests: a throwaway checkout whose tests record when they start and end, and a way to run
# .factory/check.sh on it. Source test/lib/factory.sh first.
CHECK="$ROOT/.factory/check.sh"
CO="$FX/checkout"
REC="$FX/rec"
mkdir -p "$CO/skills/ste/tools" "$CO/test" "$REC/running"
cp "$ROOT/skills/ste/tools/"* "$CO/skills/ste/tools/"
: > "$REC/counts"

# fx_rec_test <path under the checkout> <seconds to sleep> <exit status> [line...]
# Write a test that, when it starts, marks itself as running and records how many tests are running, then prints
# each line with a short pause between them, the even ones to stderr, sleeps, records the count again, stops
# running, and exits with the status.
fx_rec_test() {
  local path="$1" secs="$2" rc="$3" name line i=0
  shift 3
  name="$(echo "$path" | tr '/ ' '__')"
  mkdir -p "$(dirname "$CO/$path")"
  {
    printf '#!/usr/bin/env bash\n'
    printf "rec='%s'\n" "$REC"
    printf "touch \"\$rec/running/%s\"\n" "$name"
    printf "find \"\$rec/running\" -type f | wc -l | tr -d ' ' >> \"\$rec/counts\"\n"
    for line in "$@"; do
      i=$((i + 1))
      if [ $((i % 2)) = 0 ]; then printf "echo '%s' >&2\n" "$line"; else printf "echo '%s'\n" "$line"; fi
      printf 'sleep 0.2\n'
    done
    printf 'sleep %s\n' "$secs"
    printf "find \"\$rec/running\" -type f | wc -l | tr -d ' ' >> \"\$rec/counts\"\n"
    printf "rm \"\$rec/running/%s\"\n" "$name"
    printf 'exit %s\n' "$rc"
  } > "$CO/$path"
}

# run_check <FACTORY_CHECK_JOBS, or "unset"> [results file]: run the check on the checkout, with its output in $OUT
# and its exit status in $STATUS. Clears the recorded counts first.
run_check() {
  : > "$REC/counts"
  rm -f "$REC/running/"*
  STATUS=0
  if [ "$1" = unset ]; then
    (unset FACTORY_CHECK_JOBS; FACTORY_RESULTS="${2:-}" bash "$CHECK" "$CO") > "$OUT" 2>&1 || STATUS=$?
  else
    (FACTORY_CHECK_JOBS="$1" FACTORY_RESULTS="${2:-}" bash "$CHECK" "$CO") > "$OUT" 2>&1 || STATUS=$?
  fi
}

# max_running: the most tests that were running at once in the last run_check.
max_running() {
  sort -n "$REC/counts" | tail -1
}

# expect_overlap: in the last run_check, more than one test ran at once.
expect_overlap() {
  local m
  m="$(max_running)"
  [ "${m:-0}" -gt 1 ] || fail "the tests ran one at a time, at most ${m:-0} at once"
}

# cpus: how many CPUs the machine has.
cpus() {
  nproc 2>/dev/null || sysctl -n hw.ncpu 2>/dev/null || getconf _NPROCESSORS_ONLN
}
