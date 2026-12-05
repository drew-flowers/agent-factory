#!/usr/bin/env bash
# #122: Given a fail verdict for the head that names the newest lock, when the gate runs, then it exits 1 with
# "- verifier said: fail".
# The issue has one amendment, so the newest lock is acceptance/5.1. The PR is otherwise ready, so that is the
# gate's one reason. A pass verdict for the head that came before the fail doesn't change it.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/122-lib.sh"
locked_pr 1
fx_verdicts 9 "factory-verdict: fail $HEAD_SHA acceptance/5.1"
fx_gate 9 --dry-run
expect_one_refusal "- verifier said: fail"
fx_gate 9
expect_one_refusal "- verifier said: fail"
state_is '.pulls["9"].merged == false'
fx_verdicts 9 "factory-verdict: pass $HEAD_SHA acceptance/5.1" "factory-verdict: fail $HEAD_SHA acceptance/5.1"
fx_gate 9 --dry-run
expect_one_refusal "- verifier said: fail"
exit 0
