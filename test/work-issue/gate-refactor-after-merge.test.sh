#!/usr/bin/env bash
# The gate, run again on a merged PR of a refactor issue, flags that the issue has no lock of its own in the calls
# that are left. With a lock tag of the issue on origin, it doesn't.
source "$(dirname "$0")/../acceptance/596-lib.sh"
change() { gc_file tool.sh 'echo a better tool'; }
rf_repo
rf_head script change
gc_save
FLAG="- issue #5 is a refactor with no lock of its own"

# merged_case <tag or nothing> yes|no: the merged PR, with <tag> on origin, and whether the gate flags the refactor.
merged_case() {
  rf_pr script
  fx_state '.pulls["9"].merged = true | .pulls["9"].state = "closed"'
  [ -z "$1" ] || git -C "$ORIGIN" update-ref "refs/tags/$1" refs/gc/start || fail "setup: tag $1"
  fx_gate 9
  expect_status 0
  expect_line "GATE: ALREADY MERGED"
  if [ "$2" = yes ]; then expect_line "$FLAG"; else ! grep -q 'refactor' "$OUT" || fail "flagged with the tag $1"; fi
}
merged_case "" yes
merged_case acceptance/5 no
exit 0
