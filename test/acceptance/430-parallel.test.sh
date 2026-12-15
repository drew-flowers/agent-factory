#!/usr/bin/env bash
# #430: Given FACTORY_PARALLEL set to each of 0, -2, 2.5, two and the empty string, and PARALLEL=2 in .factory/config:
# pick-batch.sh uses <P> = 2, and prints to standard error a line that names the value it ignored and the value it
# used.
# Three ready issues whose Touches don't overlap, so the batch holds <P> of them. One fake GitHub for every case.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/430-lib.sh"
pb_repo
pb_issue 70 factory:ready
pb_issue 71 factory:ready
pb_issue 72 factory:ready

for v in 0 -2 2.5 two ""; do
  FACTORY_PARALLEL="$v" run_pick 13
  expect_status 0
  expect_print "batch 70 ready"
  expect_print "batch 71 ready"
  expect_skip 72
  # The line names FACTORY_PARALLEL and the value it ignored, quoted, and the value it used: a 2 that isn't part of
  # the quoted value.
  grep -F 'FACTORY_PARALLEL' "$OUT.stderr" | grep -F -- "'$v'" | awk -v q="'$v'" '{ i = index($0, q);
      rest = substr($0, 1, i - 1) substr($0, i + length(q)); if (rest ~ /(^|[^0-9.-])2([^0-9.]|$)/) ok = 1 }
      END { exit !ok }' \
    || fail "FACTORY_PARALLEL='$v': no line on standard error names the value it ignored and the value it used, 2"
done
echo "PASS: 430-parallel"
