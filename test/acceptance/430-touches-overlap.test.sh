#!/usr/bin/env bash
# #430: Given Touches entries: skills/shape/** and skills/shape/SKILL.md overlap. skills/shape/ and skills/shaper/x.md
# don't overlap. test/acceptance/ and test/acceptance/ overlap. skills/shape* and skills/shaper/x.md overlap.
# Two overlap when the part of one before its first "*", "?" or "[" is a prefix of the other's part before its first
# "*", "?" or "[". Each case is two ready issues with one entry each, and <P> 2: the second is in the batch only when
# the entries don't overlap. Each case starts from the same fake GitHub, and each pair is tried in both orders.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/430-lib.sh"
pb_repo

# case <first> <second> overlap|apart
case_pair() {
  local a b
  for order in 1 2; do
    if [ "$order" = 1 ]; then a="$1"; b="$2"; else a="$2"; b="$1"; fi
    pb_reset
    pb_issue 70 factory:ready none "$a"
    pb_issue 71 factory:ready none "$b"
    run_pick 13
    expect_status 0
    expect_print "batch 70 ready"
    if [ "$3" = overlap ]; then
      expect_no_batch 71
      expect_skip 71
    else
      expect_print "batch 71 ready"
    fi
  done
}

case_pair 'skills/shape/**' 'skills/shape/SKILL.md' overlap
case_pair 'skills/shape/' 'skills/shaper/x.md' apart
case_pair 'test/acceptance/' 'test/acceptance/' overlap
case_pair 'skills/shape*' 'skills/shaper/x.md' overlap
case_pair 'skills/sh?pe/' 'skills/shape/SKILL.md' overlap
case_pair 'skills/[st]*' 'skills/run-milestone/SKILL.md' overlap
case_pair 'docs/a.md' 'docs/b.md' apart
echo "PASS: 430-touches-overlap"
