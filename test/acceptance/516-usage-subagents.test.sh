#!/usr/bin/env bash
# #516: a role also counts each subagent whose chain of parentAgentId leads to an agent id of the role. coordination
# counts each request from --since on that no role counts: of the session and of its subagents.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/516-lib.sh"
u_reset
S=2026-12-17T09:00:00.000Z
# Each request has its own power of two as input and output, so each sum shows which requests it holds.
u_req "$SESSION_FILE" msg_s0 opus-x 1 0 0 0 1 2026-12-17T08:00:00.000Z
u_req "$SESSION_FILE" msg_s1 opus-x 2 0 0 0 2 2026-12-17T09:30:00.000Z
# The lander lll started the verifier vvv, which started ggg. All three are the lander's, whatever their times.
u_meta lll
u_req "$AGENTS/agent-lll.jsonl" msg_l opus-x 4 0 0 0 4 2026-12-17T01:00:00.000Z
u_meta vvv lll
u_req "$AGENTS/agent-vvv.jsonl" msg_v opus-x 8 0 0 0 8 2026-12-17T01:00:00.000Z
u_meta ggg vvv
u_req "$AGENTS/agent-ggg.jsonl" msg_g opus-x 16 0 0 0 16 2026-12-17T01:00:00.000Z
# The builder bbb.
u_meta bbb
u_req "$AGENTS/agent-bbb.jsonl" msg_b opus-x 32 0 0 0 32 2026-12-17T01:00:00.000Z
# The session started kkk, which started jjj, and no argument names either: coordination, from --since on.
u_meta kkk
u_req "$AGENTS/agent-kkk.jsonl" msg_k0 opus-x 64 0 0 0 64 2026-12-17T08:00:00.000Z
u_req "$AGENTS/agent-kkk.jsonl" msg_k1 opus-x 128 0 0 0 128 2026-12-17T09:40:00.000Z
u_meta jjj kkk
u_req "$AGENTS/agent-jjj.jsonl" msg_j opus-x 256 0 0 0 256 2026-12-17T09:41:00.000Z
u_run --since "$S" lander-12=lll builder-12=bbb
u_expect_status 0
u_expect_lines \
  'coordination opus-x input=386 cache_write=0 cache_read=0 output=386' \
  'lander-12 opus-x input=28 cache_write=0 cache_read=0 output=28' \
  'builder-12 opus-x input=32 cache_write=0 cache_read=0 output=32'

# With no argument, each request of the session and of each subagent from --since on is coordination's.
u_run --since "$S"
u_expect_status 0
u_expect_lines 'coordination opus-x input=386 cache_write=0 cache_read=0 output=386'
u_run --since 2026-12-17T00:00:00Z
u_expect_status 0
u_expect_lines 'coordination opus-x input=511 cache_write=0 cache_read=0 output=511'
exit 0
