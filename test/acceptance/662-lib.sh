# shellcheck shell=bash
# For the #662 tests of base-check.sh. Source it after test/lib/factory.sh and 326-lib.sh.
# The usual PR: issue 5's branch from main, with one test, test/acceptance/5.test.sh, that fails on main and passes
# on the branch, locked on origin as acceptance/5. main has a passing test, test/old.test.sh, and this repo's check.
# main moved on after the branch started, to a commit on which the issue's test passes.

BASE_CHECK="$ROOT/skills/verify-pr/tools/base-check.sh"

# rec_line <path under $WORK> <word> [command]: write a test that records <word> in $REC/ran, then exits with the
# status of <command>, true by default.
rec_line() {
  mkdir -p "$(dirname "$WORK/$1")"
  printf '#!/usr/bin/env bash\necho %q >> %q\n%s\n' "$2" "$REC/ran" "${3:-true}" > "$WORK/$1"
}

# issue_test <n> [word]: issue 5's test file <n>.test.sh, which passes only where change-5.txt is.
issue_test() { rec_line "test/acceptance/$1.test.sh" "${2:-test/acceptance/$1.test.sh}" '[ -f change-5.txt ]'; }

# base_repo: the repo with main as the header says, before the branch.
base_repo() {
  fx_repo main on
  fx_on main
  cp "$CHECK" "$WORK/.factory/check.sh"
  fx_steps "$WORK"
  rec_line test/old.test.sh test/old.test.sh
  fx_commit main "Use this repo's check on main, with a test"
}

# finish_pr: commit the code of the PR, move main on, and leave the clone detached at the PR's head.
finish_pr() {
  local head
  echo "change for #5" > "$WORK/change-5.txt"
  fx_commit_here "Implement #5"
  head="$(git -C "$WORK" rev-parse HEAD)"
  fx_on main
  echo "merged later" > "$WORK/change-5.txt"
  fx_commit main "Move main on"
  g switch -q --detach "$head"
  clear_records
}

# usual_pr [test name]...: the usual PR, with a test file for each name, 5 by default.
usual_pr() {
  local n
  base_repo
  fx_issue_branch 5 main
  for n in "${@:-5}"; do issue_test "$n"; done
  fx_commit_here "Add acceptance tests for #5"
  fx_lock_ref tag acceptance/5
  finish_pr
}

# base_check [args...]: run base-check.sh in the clone. Sets STATUS. Standard output goes to $FX/stdout, standard
# error to $FX/stderr, and both to $OUT.
base_check() {
  export STATUS=0
  (cd "$WORK" && bash "$BASE_CHECK" "$@") > "$FX/stdout" 2> "$FX/stderr" || STATUS=$?
  cat "$FX/stdout" "$FX/stderr" > "$OUT"
}

# expect_ran <word>...: exactly these tests ran since the records were cleared.
expect_ran() {
  [ "$(ran)" = "$(printf '%s\n' "$@" | LC_ALL=C sort)" ] || fail "expected to run $*, but ran: $(ran | tr '\n' ' ')"
}
