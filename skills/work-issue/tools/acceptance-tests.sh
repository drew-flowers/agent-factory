# shellcheck shell=bash
# The files in ACCEPTANCE_DIR, and which of them are tests. Source it. Runs on macOS's bash 3.2.

# is_acceptance_test <path>: ACCEPTANCE_TESTS makes the file a test. Each file is one when ACCEPTANCE_TESTS is unset
# or empty, or isn't a regex that grep -E can read.
is_acceptance_test() {
  local rc=0
  [ -n "${ACCEPTANCE_TESTS:-}" ] || return 0
  printf '%s\n' "$1" | grep -qE -- "$ACCEPTANCE_TESTS" || rc=$?
  [ "$rc" != 1 ]
}

# pick_acceptance_tests: print each path on stdin that is_acceptance_test makes a test. Each path ends with a NUL.
pick_acceptance_tests() {
  local f
  while IFS= read -r -d '' f; do
    ! is_acceptance_test "$f" || printf '%s\0' "$f"
  done
}

# in_acceptance <path>: whether the path is in ACCEPTANCE_DIR.
in_acceptance() { case "$1" in "${ACCEPTANCE_DIR%/}"/*) ;; *) return 1 ;; esac; }

# acceptance_changes <git diff argument>...: print each file in ACCEPTANCE_DIR that the diff adds or changes, each one
# ended by a NUL. A renamed file counts by its new name.
acceptance_changes() { git diff --no-renames --diff-filter=d --name-only -z "$@" -- "$ACCEPTANCE_DIR"; }

# outside_acceptance <commit> <git diff option>...: git diff of the files outside ACCEPTANCE_DIR that <commit> changes.
# With --quiet, it exits 0 when there's none, 1 when there's one, and with another status when it can't read them.
outside_acceptance() {
  local commit="$1"
  shift
  git diff --no-renames "$@" "$commit^" "$commit" -- . ":(exclude,literal)$ACCEPTANCE_DIR"
}
