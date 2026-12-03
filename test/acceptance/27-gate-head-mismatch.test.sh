#!/usr/bin/env bash
# #27: Given an otherwise ready PR whose head on the fake GitHub differs from the head the gate fetches, when
# the gate runs, then it exits 1 and gives one reason: "- fetched head doesn't match the PR".
# FACTORY_GATE_RETRY_WAIT=0, so this test doesn't wait for the gate's retries. 27-gate-retry-wait is the one
# test that does.
source "$(dirname "$0")/../lib/factory.sh"
fx_repo main on
fx_pr_stale_head 5 9
FACTORY_GATE_RETRY_WAIT=0 fx_gate 9 --dry-run
expect_one_refusal "- fetched head doesn't match the PR"
