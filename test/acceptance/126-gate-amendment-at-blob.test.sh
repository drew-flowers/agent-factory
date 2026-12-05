#!/usr/bin/env bash
# #126: Given a first lock acceptance/<N> at a commit, and an amendment tag acceptance/<N>.1 at a blob, when the gate
# runs on the PR, then it refuses. Its output names acceptance/<N>.1 and says that it isn't a commit.
# The tag is a plain ref to the blob, or an annotated tag of it. The blob is the PR's test, the first lock's test,
# or another file.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/126-lib.sh"

for kind in plain annotated; do
  for text in 'exit 0 # changed to fit the code' 'exit 0 # locked' 'not a test'; do
    ( source "$(dirname "$0")/../lib/factory.sh"
      source "$(dirname "$0")/126-lib.sh"
      pr_with_first_lock 'exit 0 # changed to fit the code'
      tag_on_origin "$kind" acceptance/5.1 "$(origin_blob "$text")"
      fx_pr_open 5 9
      fx_gate 9 --dry-run
      expect_status 1
      expect_line "GATE: NOT READY"
      expect_not_a_commit acceptance/5.1
      refuses_for_real
      expect_not_a_commit acceptance/5.1
    ) || { echo "case: a $kind tag acceptance/5.1 at a blob of '$text'" >&2; exit 1; }
  done
done
exit 0
