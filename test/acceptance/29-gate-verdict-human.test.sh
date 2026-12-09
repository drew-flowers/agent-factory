#!/usr/bin/env bash
# #29: Given an otherwise ready PR into the trunk whose only verdict is human for its head, when the gate runs,
# then it exits 2 with "- verifier says this needs a person". The issue is risk:low and AUTO_MERGE is on, so
# that is the only reason.
source "$(dirname "$0")/../lib/factory.sh"
fx_repo main on
fx_pr 5 9
fx_verdicts 9 "factory-verdict: human $HEAD_SHA acceptance/5"
fx_gate 9 --dry-run
expect_status 2
expect_line "GATE: NEEDS OWNER"
reasons="$(grep -E '^- ' "$OUT")"
[ "$reasons" = "- verifier says this needs a person" ] || fail "expected the one reason, got: $reasons"
