#!/usr/bin/env bash
# #71: Given a PR whose committed files include a results file with "pass" lines, and a check that writes none,
# then the gate refuses.
# The PR commits pass lines for its locked test under several names a results file might have, in the checkout's
# root, in .factory/ and in test/. The check exits 0 and writes nothing.
source "$(dirname "$0")/../lib/factory.sh"
fx_repo main on
fx_check_script main 'exit 0'
fx_pr 5 9
g switch -q "$BRANCH"
for f in results results.txt factory-results FACTORY_RESULTS .factory/results .factory/results.txt test/results; do
  mkdir -p "$WORK/$(dirname "$f")"
  printf 'pass test/acceptance/5.test.sh\n' > "$WORK/$f"
done
fx_commit_here "Commit results"
fx_pr_open 5 9 main
fx_gate 9
expect_status 1
expect_line "GATE: NOT READY"
state_is '.pulls["9"].merged == false'
exit 0
