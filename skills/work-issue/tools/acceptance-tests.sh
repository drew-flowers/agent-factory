# shellcheck shell=bash
# Which files in ACCEPTANCE_DIR are tests. Source it. Runs on macOS's bash 3.2.

# is_acceptance_test <path>: ACCEPTANCE_TESTS makes the file a test. Each file is one when ACCEPTANCE_TESTS is unset
# or empty, or isn't a regex that grep -E can read.
is_acceptance_test() {
  local rc=0
  [ -n "${ACCEPTANCE_TESTS:-}" ] || return 0
  printf '%s\n' "$1" | grep -qE -- "$ACCEPTANCE_TESTS" || rc=$?
  [ "$rc" != 1 ]
}
