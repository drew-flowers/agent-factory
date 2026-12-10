# shellcheck shell=bash
# For the #61 tests of lock-tests.sh's wait for the lock tag. Source it after test/lib/factory.sh.
# lock-tests.sh polls origin and the issue's comments, then sleeps, until FACTORY_LOCK_WAIT runs out. No test
# sleeps for real (ADR 0042): a test runs lock-tests.sh with the fake sleep on PATH, which does what the test says
# at each poll instead.

# fake_sleep <code>: write a fake sleep to $FX/fake-sleep/sleep. Each call appends its argument to $FX/slept, then
# runs <code>, bash with ORIGIN and REAL_SLEEP, the real sleep, set. Run lock-tests.sh with
# PATH="$FX/fake-sleep:$PATH". $FX/slept is empty until the first call.
fake_sleep() {
  mkdir -p "$FX/fake-sleep"
  {
    echo '#!/usr/bin/env bash'
    printf 'ORIGIN=%q REAL_SLEEP=%q\n' "$ORIGIN" "$(command -v sleep)"
    printf 'echo "$1" >> %q\n' "$FX/slept"
    printf '%s\n' "$1"
  } > "$FX/fake-sleep/sleep"
  chmod +x "$FX/fake-sleep/sleep"
  : > "$FX/slept"
}
