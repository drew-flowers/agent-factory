#!/usr/bin/env bash
# The gate, run again on a merged PR for an issue with no lock (#228), flags "issue #N has no locked tests" in the
# calls that are left. With a lock tag of the issue on origin, or a lock tag of another issue, it flags that only
# when the tag isn't the issue's.
source "$(dirname "$0")/../lib/factory.sh"

# run_case <tag or nothing> yes|no: the merged PR, with <tag> on origin, and whether the gate flags no lock.
run_case() {
  ( source "$(dirname "$0")/../lib/factory.sh"
    source "$(dirname "$0")/../acceptance/228-lib.sh"
    nolock_repo off
    nolock_branch milestone-2
    nolock_open milestone-2
    [ -z "$1" ] || git -C "$WORK" push -q origin "origin/main:refs/tags/$1" 2>/dev/null || fail "setup: push $1"
    fx_state '.pulls["9"].merged = true | .pulls["9"].state = "closed"'
    fx_gate 9
    expect_status 0
    expect_line "GATE: ALREADY MERGED"
    if [ "$2" = yes ]; then
      expect_line "- issue #5 has no locked tests"
      fx_comments 9 | grep '^"factory-flags:' | grep -qF 'issue #5 has no locked tests' \
        || fail "the factory-flags: comment doesn't say that issue #5 has no locked tests"
    else
      ! grep -q 'no locked tests' "$OUT" || fail "the gate flagged no lock"
    fi
  ) || { echo "in the case: tag '$1'" >&2; exit 1; }
}
run_case "" yes
run_case acceptance/50 yes
run_case acceptance/5 no
run_case acceptance/5.1 no
exit 0
