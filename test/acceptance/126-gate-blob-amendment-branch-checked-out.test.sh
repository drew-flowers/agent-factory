#!/usr/bin/env bash
# #126: Given a first lock acceptance/<N> at a commit, an amendment tag acceptance/<N>.1 at a blob, and a PR that
# changes a locked test, when the gate runs from a clone with the PR's branch checked out, then it refuses.
# There, the clone's index holds the PR's tests, so a gate that read the locked tests from the index would pass them.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/126-lib.sh"

for kind in plain annotated; do
  for run in --dry-run ""; do
    ( source "$(dirname "$0")/../lib/factory.sh"
      source "$(dirname "$0")/126-lib.sh"
      changed='exit 0 # changed to fit the code'
      pr_with_first_lock "$changed"
      tag_on_origin "$kind" acceptance/5.1 "$(origin_blob "$changed")"
      fx_pr_open 5 9
      g switch -q "$BRANCH"
      [ "$(git -C "$WORK" rev-parse HEAD)" = "$HEAD_SHA" ] || fail "setup: the clone isn't at the PR's head"
      [ "$(git -C "$WORK" rev-parse "refs/tags/acceptance/5:test/acceptance/5.test.sh")" \
        != "$(git -C "$WORK" rev-parse "$HEAD_SHA:test/acceptance/5.test.sh")" ] \
        || fail "setup: the PR doesn't change the locked test"
      fx_gate 9 ${run:+"$run"}
      expect_status 1
      expect_line "GATE: NOT READY"
      state_is '.pulls["9"].merged == false'
    ) || { echo "case: a $kind tag acceptance/5.1 at a blob, PR branch checked out, gate run with '$run'" >&2; exit 1; }
  done
done
exit 0
