#!/usr/bin/env bash
# #27: Given a PR whose head on the fake GitHub differs from the head the gate fetches, and no
# FACTORY_GATE_RETRY_WAIT, when the gate runs, then it takes at least 12 seconds before it refuses. Its output
# is the same as with FACTORY_GATE_RETRY_WAIT=0.
# This is the one test that waits for the gate's retries.
source "$(dirname "$0")/../lib/factory.sh"
fx_repo main on
fx_pr_stale_head 5 9
unset FACTORY_GATE_RETRY_WAIT
start="$(now_ms)"
fx_gate 9 --dry-run
took=$(( $(now_ms) - start ))
expect_one_refusal "- fetched head doesn't match the PR"
[ "$took" -ge 12000 ] || fail "the gate refused after ${took} ms without FACTORY_GATE_RETRY_WAIT"
cp "$OUT" "$FX/out-waited"
FACTORY_GATE_RETRY_WAIT=0 fx_gate 9 --dry-run
diff "$FX/out-waited" "$OUT" > "$FX/out-diff" || fail "the output differs with FACTORY_GATE_RETRY_WAIT=0: $(cat "$FX/out-diff")"
