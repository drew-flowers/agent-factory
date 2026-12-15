#!/usr/bin/env bash
# pick-batch.sh, for members of #430's classes that its locked tests don't check:
# - Touches entries whose part before the first "*", "?" or "[" is empty overlap each other, and every entry.
# - When FACTORY_PARALLEL is a whole number of 1 or more, PARALLEL in .factory/config doesn't matter, and no message
#   names it. When PARALLEL is the value it ignores, the message names the value it used.
# Each case starts from the same fake GitHub.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/../acceptance/430-lib.sh"
pb_repo

for pair in '*.md|*.sh' '**|**' '*|skills/a.md' '[ab]/x|c/y'; do
  pb_reset
  pb_issue 70 factory:ready none "${pair%%|*}"
  pb_issue 71 factory:ready none "${pair#*|}"
  run_pick 13
  expect_status 0
  expect_print "batch 70 ready"
  expect_no_batch 71
done

pb_reset
pb_issue 70 factory:ready
pb_issue 71 factory:ready
pb_issue 72 factory:ready
printf 'PARALLEL=0\n' > "$WORK/.factory/config"
FACTORY_PARALLEL=3 run_pick 13
expect_status 0
expect_print "batch 72 ready"
[ ! -s "$OUT.stderr" ] || fail "with FACTORY_PARALLEL=3, pick-batch.sh wrote to standard error: $(cat "$OUT.stderr")"

run_pick 13
expect_status 0
expect_print "batch 70 ready"
expect_skip 71
grep -qF "PARALLEL='0'" "$OUT.stderr" && grep -qF '<P> = 1' "$OUT.stderr" \
  || fail "with PARALLEL=0, the message doesn't name the value it ignored and 1: $(cat "$OUT.stderr")"
echo "PASS: pick-batch"
