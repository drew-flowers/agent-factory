#!/usr/bin/env bash
# #122: Given two verdicts for the head, where the older names the newest lock and the newer names an older lock,
# when the gate runs, then it exits 1.
# Both are pass verdicts, each in a comment of its own, and the PR is otherwise ready. In the other order, the
# newer verdict names the newest lock, and the gate would merge the PR: the test shows that first.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/122-lib.sh"
locked_pr 1
fx_verdicts 9 "factory-verdict: pass $HEAD_SHA acceptance/5" "factory-verdict: pass $HEAD_SHA acceptance/5.1"
would_merge
fx_verdicts 9 "factory-verdict: pass $HEAD_SHA acceptance/5.1" "factory-verdict: pass $HEAD_SHA acceptance/5"
refused
exit 0
