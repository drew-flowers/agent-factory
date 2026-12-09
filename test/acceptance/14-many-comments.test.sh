#!/usr/bin/env bash
# #14: Given a REST-only gh and a PR with more than 30 comments, when the gate looks for the verdict,
# then it reads every comment.
source "$(dirname "$0")/../lib/factory.sh"
fx_repo main on
fx_pr 3 7
# 130 comments, so one page of 30 or of 100 isn't enough. The verdict is the last one.
fx_state '.comments["7"] = ([range(1; 130)] | map({id: ., body: "comment \(.)"})) + .comments["7"]'
fx_gate 7 --dry-run
expect_status 0
expect_line "GATE: WOULD MERGE into main"
