#!/usr/bin/env bash
# #14: Given a REST-only gh and an issue with more than 30 labels, when the gate reads the issue,
# then it finds each label.
source "$(dirname "$0")/../lib/factory.sh"
fx_repo main on
fx_pr 3 7
# 35 labels. risk:low is the last one, so a gate that reads only the first page sees no risk label.
fx_state '.issues["3"].labels = ([range(1; 35)] | map({name: "label-\(.)"})) + [{name: "risk:low"}]'
fx_gate 7 --dry-run
expect_status 0
expect_line "GATE: WOULD MERGE into main"
