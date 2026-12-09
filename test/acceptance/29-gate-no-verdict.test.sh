#!/usr/bin/env bash
# #29: Given an otherwise ready PR with no verdict line, when the gate runs, then it exits 1 with
# "- no verdict for <head>: run verify-pr". The PR has a comment that isn't a verdict.
source "$(dirname "$0")/../lib/factory.sh"
fx_repo main on
fx_pr 5 9
fx_verdicts 9 "Looks good to me."
fx_gate 9 --dry-run
expect_one_refusal "- no verdict for $HEAD_SHA: run verify-pr"
