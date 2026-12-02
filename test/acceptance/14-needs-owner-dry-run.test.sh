#!/usr/bin/env bash
# #14: Given a REST-only gh, a ready PR and AUTO_MERGE=off, when the gate runs with --dry-run, then it exits 2.
source "$(dirname "$0")/../lib/factory.sh"
fx_repo main off
fx_pr 3 7
fx_gate 7 --dry-run
expect_status 2
