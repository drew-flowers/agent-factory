#!/usr/bin/env bash
# #29: Given an otherwise ready PR whose only verdict is fail for its head, when the gate runs, then it exits 1
# with "- verifier said: fail".
source "$(dirname "$0")/../lib/factory.sh"
fx_repo main on
fx_pr 5 9
fx_verdicts 9 "factory-verdict: fail $HEAD_SHA acceptance/5"
fx_gate 9 --dry-run
expect_one_refusal "- verifier said: fail"
