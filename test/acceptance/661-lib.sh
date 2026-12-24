# shellcheck shell=bash
# For the #661 tests. Source test/lib/factory.sh first.

# fx661_recording_check: make main's check record, in $FX/only and $FX/shard, the value of FACTORY_ONLY_TESTS and
# FACTORY_CHECK_SHARD that it sees, or "<unset>", and report every file under test/ as passed.
fx661_recording_check() {
  # shellcheck disable=SC2016
  fx_check_script main 'printf "%s" "${FACTORY_ONLY_TESTS-<unset>}" > '"'$FX/only'"'
printf "%s" "${FACTORY_CHECK_SHARD-<unset>}" > '"'$FX/shard'"'
'"$FX_PASS_ALL"
}

# fx661_file <path under the clone> [text]: write a script, a passing one by default.
fx661_file() {
  mkdir -p "$(dirname "$WORK/$1")"
  printf '#!/usr/bin/env bash\n%s\n' "${2:-exit 0}" > "$WORK/$1"
}

# fx661_lock: run lock-tests.sh, which must run the check and exit 0.
fx661_lock() {
  rm -f "$FX/only" "$FX/shard"
  fx_lock "$@"
  expect_status 0
  [ -f "$FX/only" ] || fail "lock-tests.sh didn't run the check"
}

# expect_only <path>...: the check saw FACTORY_ONLY_TESTS with exactly these paths, one a line, in any order.
expect_only() {
  local want got
  want="$(printf '%s\n' "$@" | LC_ALL=C sort)"
  got="$(LC_ALL=C sort "$FX/only")"
  [ "$got" = "$want" ] || fail "FACTORY_ONLY_TESTS was:
$got
not:
$want"
}
