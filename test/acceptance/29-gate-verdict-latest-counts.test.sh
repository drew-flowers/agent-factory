#!/usr/bin/env bash
# #29: Given a fail verdict and then a pass verdict for the same head, when the gate runs, then the pass
# counts. Given pass and then fail, the fail counts.
# The PR is otherwise ready, so the pass makes the gate exit 0 with --dry-run, and the fail makes it exit 1
# with "- verifier said: fail".
source "$(dirname "$0")/../lib/factory.sh"
fx_repo main on
fx_pr 5 9
fx_verdicts 9 "factory-verdict: fail $HEAD_SHA acceptance/5" "factory-verdict: pass $HEAD_SHA acceptance/5"
fx_gate 9 --dry-run
expect_status 0
expect_line "GATE: WOULD MERGE into main"
fx_verdicts 9 "factory-verdict: pass $HEAD_SHA acceptance/5" "factory-verdict: fail $HEAD_SHA acceptance/5"
fx_gate 9 --dry-run
expect_one_refusal "- verifier said: fail"
