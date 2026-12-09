#!/usr/bin/env bash
# #144: Given a hand-made lock commit, when `lock-tests.sh <N>` runs, then it exits with a status other than 0.
# Its output names each file outside ACCEPTANCE_DIR.
# The cases are in 144-lib.sh: code with the tests, code alone, several files with awkward names, a deleted file,
# a file moved into ACCEPTANCE_DIR, a changed mode, a folder or file whose name starts as ACCEPTANCE_DIR's does,
# an ACCEPTANCE_DIR set to another folder, a milestone base, and a branch already on origin.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/123-lib.sh"
source "$(dirname "$0")/144-lib.sh"
run_case() { # <name>
  ( source "$(dirname "$0")/../lib/factory.sh"
    setup_case "$1"
    hand_change "$1"
    fx_lock 5
    [ "$STATUS" != 0 ] || fail "lock-tests.sh exited 0"
    while IFS= read -r f; do
      grep -qF -- "$f" "$OUT" || fail "the output doesn't name $f"
    done <<<"$OUTSIDE"
  ) || { echo "case: $1" >&2; exit 1; }
}
for c in $CODE_CASES; do run_case "$c"; done
exit 0
