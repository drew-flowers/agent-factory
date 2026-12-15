# shellcheck shell=bash
# For the #461 tests of check-criteria's build-branch.sh. Source it after test/lib/factory.sh.
# bb_repo builds the fixture: the develop repo of #15, whose default branch is master and whose trunk is develop, so
# that the trunk isn't the default branch. Origin also has milestone-7, and the branches that each case names.

# shellcheck disable=SC2034 # The tests that source this read BUILD_BRANCH.
BUILD_BRANCH="$ROOT/skills/check-criteria/tools/build-branch.sh"

# bb_repo [branch...]: the develop repo of #15, with milestone-7 and each named branch on origin, all at develop.
bb_repo() {
  fx_develop_repo
  local b
  for b in milestone-7 "$@"; do
    git -C "$ORIGIN" update-ref "refs/heads/$b" refs/heads/develop || fail "create the branch $(printf %q "$b")"
  done
  g fetch -q origin
}

# run_bb [args...]: run build-branch.sh in the clone. Sets STATUS. Standard output goes to $OUT.stdout, standard
# error to $OUT.stderr, and both to $OUT.
run_bb() {
  STATUS=0
  (cd "$WORK" && bash "$BUILD_BRANCH" "$@") > "$OUT.stdout" 2> "$OUT.stderr" || STATUS=$?
  cat "$OUT.stdout" "$OUT.stderr" > "$OUT"
}

# expect_prints <name> <what ran>: build-branch.sh exited 0, and its standard output is one line, <name>.
expect_prints() {
  [ "$STATUS" = 0 ] || fail "$2: expected exit status 0, got $STATUS"
  [ "$(cat "$OUT.stdout")" = "$1" ] && [ "$(wc -l < "$OUT.stdout")" -eq 1 ] \
    || fail "$2: expected one line on standard output, $(printf %q "$1"), got: $(printf %q "$(cat "$OUT.stdout")")"
}

# expect_fails <status> <what ran>: build-branch.sh exited <status>, and printed nothing on standard output.
expect_fails() {
  [ "$STATUS" = "$1" ] || fail "$2: expected exit status $1, got $STATUS"
  [ ! -s "$OUT.stdout" ] || fail "$2: expected nothing on standard output, got: $(cat -v "$OUT.stdout")"
}

# expect_stderr_has <file> <what ran>: each line of <file> is a line of build-branch.sh's standard error.
expect_stderr_has() {
  local l
  [ -s "$1" ] || fail "$2: the expected error is empty"
  while IFS= read -r l; do
    grep -qF -- "$l" "$OUT.stderr" || fail "$2: standard error lacks the line: $l"
  done < "$1"
}

# trunk_now: run trunk.sh in the clone, and print what it prints on standard output.
trunk_now() { (cd "$WORK" && bash "$TRUNK_SH"); }
