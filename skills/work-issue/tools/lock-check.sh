# shellcheck shell=bash
# The check that lock-tests.sh runs before a lock. lock-tests.sh sources it, and sets ACCEPTANCE_DIR. find_request
# comes from lock-request.sh, and unset_check_settings, acceptance_changes and pick_acceptance_tests from
# check-settings.sh and acceptance-tests.sh. Runs on macOS's bash 3.2.
: "${ACCEPTANCE_DIR-}" "${request-}"

# is_new <path> <new test>...: <path> is one of the new tests.
is_new() {
  local p="$1" f; shift
  for f in "$@"; do [ "$f" != "$p" ] || return 0; done
  return 1
}

# find_lock_tests <git diff arguments>...: set lock_tests to the test files that the diff adds or changes and that
# exist, one a line. A test file is a file in ACCEPTANCE_DIR that ACCEPTANCE_TESTS matches, as the gate matches it,
# or each file there when ACCEPTANCE_TESTS is unset.
find_lock_tests() {
  local f
  lock_tests=""
  while IFS= read -r -d '' f; do
    [ -e "$f" ] || continue
    lock_tests="$lock_tests$f"$'\n'
  done < <(acceptance_changes "$@" | pick_acceptance_tests)
}

# check_tests <undo> <git diff arguments>...: run the checkout's .factory/check.sh with FACTORY_RESULTS before a
# request for a lock. The new tests are the files in ACCEPTANCE_DIR that the diff names. Refuse, with nothing
# committed, posted or pushed, if the check reports no results, or a fail line for anything but the new tests:
# another test, or a step such as shellcheck. New tests may fail. A refusal ends with what <undo> prints.
# FACTORY_ONLY_TESTS holds the test files of the lock, and is unset when there are none, so the check then runs
# every test. The caller's FACTORY_ONLY_TESTS, FACTORY_CHECK_SHARD and FACTORY_CHECK_TESTS don't reach the check,
# so none of them drops a test of the lock.
check_tests() {
  local undo="$1" new=() f rdir results line bad=""
  shift
  while IFS= read -r -d '' f; do new+=("$f"); done < <(git diff --name-only -z "$@" -- "$ACCEPTANCE_DIR")
  rdir="$(mktemp -d)"; results="$rdir/results"
  echo "running the check before locking: .factory/check.sh"
  find_lock_tests "$@"
  (
    unset_check_settings
    [ -z "$lock_tests" ] || export FACTORY_ONLY_TESTS="${lock_tests%$'\n'}"
    FACTORY_RESULTS="$results" bash .factory/check.sh .
  ) > "$rdir/output" 2>&1 || true
  if [ ! -f "$results" ] || ! LC_ALL=C grep -aq '[^[:space:]]' "$results"; then
    git reset -q -- "$ACCEPTANCE_DIR"
    echo "the check reported no test results, so lock-tests.sh can't tell what fails. Its output: $rdir/output" >&2
    "$undo"
    exit 1
  fi
  while IFS= read -r line || [ -n "$line" ]; do
    case "$line" in "fail "*) is_new "${line#fail }" ${new[@]+"${new[@]}"} || bad="$bad$line"$'\n' ;; esac
  done < <(LC_ALL=C tr -d '\r' < "$results")
  if [ -n "$bad" ]; then
    git reset -q -- "$ACCEPTANCE_DIR"
    echo "the check fails on more than the new tests, so locking them now would lock a test that may be wrong." >&2
    printf '%s' "$bad" >&2
    echo "Fix these, then run lock-tests.sh again. The check's output: $rdir/output" >&2
    "$undo"
    exit 1
  fi
}

# check_commit <commit> <undo>: check_tests for the tests that <commit> adds or changes, unless the issue already
# has the request for the lock of <commit>.
check_commit() {
  find_request "$1"
  [ -n "$request" ] || check_tests "$2" "$1^" "$1"
}
