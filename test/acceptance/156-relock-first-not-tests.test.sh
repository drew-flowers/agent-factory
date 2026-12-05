#!/usr/bin/env bash
# #156: Given a branch whose first commit after the base changes a file outside `ACCEPTANCE_DIR`, and no lock tag,
# when `lock-tests.sh <N>` runs, then it posts no `factory-lock:` comment and exits 1.
# The first commit: a code commit before a lock commit; a commit with the lock commit's subject that adds the test
# and code, or deletes a file, before a code commit; that commit alone; code commits and no test at all; or a code
# commit before a lock commit for an issue in a milestone. The branch is on origin, and nothing is staged.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/123-lib.sh"
source "$(dirname "$0")/144-lib.sh"
source "$(dirname "$0")/156-lib.sh"
run_case() { # <name> [setup case]
  ( source "$(dirname "$0")/../lib/factory.sh"
    setup_case "${2:-plain}"
    case "$1" in
      code-first) code_commit a; fx_write_test 5 'exit 0'; lock_commit; code_commit b ;;
      mixed) fx_write_test 5 'exit 0'; echo code > "$WORK/code.txt"; lock_commit; code_commit b ;;
      mixed-alone) fx_write_test 5 'exit 0'; echo code > "$WORK/code.txt"; lock_commit ;;
      deletes) fx_write_test 5 'exit 0'; g rm -q README.md; lock_commit; code_commit b ;;
      no-test) code_commit a; code_commit b ;;
      milestone) code_commit a; fx_write_test 5 'exit 0'; lock_commit; code_commit b ;;
    esac
    g push -q origin "$BRANCH"
    first="$(git -C "$WORK" rev-list --reverse HEAD --not "origin/$BASE" | head -n 1)"
    [ -n "$(git -C "$WORK" diff --name-only "$first^" "$first" -- . ':(exclude)test/acceptance')" ] \
      || fail "setup: the first commit changes nothing outside test/acceptance"
    git -C "$WORK" diff --cached --quiet || fail "setup: something is staged"
    FACTORY_LOCK_WAIT=1 fx_lock 5
    expect_status 1
    [ -z "$(lock_comments)" ] || fail "a factory-lock: comment appeared: $(lock_comments)"
  ) || { echo "case: $1" >&2; exit 1; }
}
for c in code-first mixed mixed-alone deletes no-test; do run_case "$c"; done
run_case milestone milestone
exit 0
