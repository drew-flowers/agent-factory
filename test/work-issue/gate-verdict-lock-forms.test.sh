#!/usr/bin/env bash
# The lock in a verdict, beyond #122's criteria: verdicts for the head that the gate must not count, each with
# the one reason that the gate gives. The issue has one amendment, so the newest lock is acceptance/5.1.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/../acceptance/122-lib.sh"
locked_pr 1

# one_reason <reason> <comment>...: with these comments on the PR, the gate refuses it for the one reason.
one_reason() {
  local reason="$1"
  shift
  fx_verdicts 9 "$@"
  fx_gate 9 --dry-run
  expect_one_refusal "$reason"
}

# A human or a fail verdict that names an older lock doesn't count either, so the reason is the lock.
for v in human fail; do
  one_reason "- the verdict judged acceptance/5, and acceptance/5.1 is newer: run verify-pr" \
    "factory-verdict: $v $HEAD_SHA acceptance/5"
done
# A name that is no lock of the issue on origin. Words after the name are part of it.
for name in acceptance/5.2 acceptance/6 "acceptance/5.1 or so"; do
  one_reason "- the verdict judged $name, which isn't a lock of issue #5 on origin: run verify-pr" \
    "factory-verdict: pass $HEAD_SHA $name"
done
# The newest line for the head counts, also when it names no lock.
one_reason "- the verdict names no lock: run verify-pr" \
  "factory-verdict: pass $HEAD_SHA acceptance/5.1" "factory-verdict: pass $HEAD_SHA"

# More than one space, or a tab, before the lock's name doesn't change the name.
for line in "factory-verdict: pass $HEAD_SHA  acceptance/5.1" "factory-verdict: pass $HEAD_SHA"$'\t'"acceptance/5.1 "; do
  fx_verdicts 9 "$line"
  would_merge
done
exit 0
