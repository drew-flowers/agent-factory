#!/usr/bin/env bash
# #516: usage.sh prints the usage of a role and a model, from the transcripts of the current session.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/516-lib.sh"
u_reset
S=2026-12-17T09:00:00.000Z

# Coordination: only the session's own requests from --since on. Two models are two lines.
u_req "$SESSION_FILE" msg_old opus-x 1000 1000 0 1000 1000 2026-12-17T08:00:00.000Z
u_req "$SESSION_FILE" msg_a opus-x 1 2 3 4 5 2026-12-17T09:30:00.000Z
u_req "$SESSION_FILE" msg_b opus-x 10 20 30 40 50 2026-12-17T09:31:00.000Z
u_req "$SESSION_FILE" msg_c haiku-x 100 200 300 400 500 2026-12-17T09:32:00.000Z
# A builder: the whole transcript of its agent id, whatever its times. A second id of the same role adds to it.
u_req "$AGENTS/agent-aaa111.jsonl" msg_b1 opus-x 7 0 0 0 7 2026-12-17T01:00:00.000Z
u_req "$AGENTS/agent-bbb222.jsonl" msg_b2 opus-x 3 0 0 0 3 2026-12-17T01:00:00.000Z
u_req "$AGENTS/agent-ccc333.jsonl" msg_l1 haiku-x 5 6 7 8 9
u_run --since "$S" builder-12=aaa111 builder-12=bbb222 lander-12=ccc333
u_expect_status 0
u_expect_lines \
  'coordination opus-x input=11 cache_write=55 cache_read=44 output=55' \
  'coordination haiku-x input=100 cache_write=500 cache_read=400 output=500' \
  'builder-12 opus-x input=10 cache_write=0 cache_read=0 output=10' \
  'lander-12 haiku-x input=5 cache_write=13 cache_read=8 output=9'
# coordination comes first.
[ "$(head -n 1 "$OUT" | cut -d' ' -f1)" = coordination ] || fail "the first line isn't coordination: $(cat "$OUT")"

# A request on several lines with one message id counts once.
u_reset
u_req "$SESSION_FILE" msg_d opus-x 1 2 3 4 5
u_req "$SESSION_FILE" msg_d opus-x 1 2 3 4 5
u_req "$SESSION_FILE" msg_d opus-x 1 2 3 4 5
u_req "$AGENTS/agent-aaa111.jsonl" msg_e opus-x 2 2 2 2 2
u_req "$AGENTS/agent-aaa111.jsonl" msg_e opus-x 2 2 2 2 2
u_run --since "$S" builder=aaa111
u_expect_status 0
u_expect_lines 'coordination opus-x input=1 cache_write=5 cache_read=4 output=5' \
  'builder opus-x input=2 cache_write=4 cache_read=2 output=2'

# cache_write adds the writes of every duration.
u_reset
u_req "$SESSION_FILE" msg_f opus-x 0 40 2 0 0
u_req "$SESSION_FILE" msg_g opus-x 0 0 60 0 0
u_run --since "$S"
u_expect_status 0
u_expect_lines 'coordination opus-x input=0 cache_write=102 cache_read=0 output=0'

# A role with no transcript file is unknown, and the other roles still print.
u_reset
u_req "$SESSION_FILE" msg_h opus-x 1 1 1 1 1
u_run --since "$S" builder-1=nofile
u_expect_status 0
u_expect_lines 'coordination opus-x input=1 cache_write=2 cache_read=1 output=1' 'builder-1 usage: unknown'

# No transcript of the session.
rm -rf "$CCD"
mkdir -p "$CCD/projects"
u_run --since "$S"
u_expect_status 0
u_expect_lines 'coordination usage: unknown'
rm -rf "$CCD"
u_run --since "$S" builder-1=aaa111
u_expect_status 0
u_expect_lines 'coordination usage: unknown' 'builder-1 usage: unknown'

# A transcript in which no line reads as a request's usage.
u_reset
printf '%s\n' '{"type":"user","message":{"role":"user","content":"hi"}}' 'not json' '' '{"a":1}' > "$SESSION_FILE"
printf '%s\n' 'tokens: 5' > "$AGENTS/agent-aaa111.jsonl"
: > "$AGENTS/agent-bbb222.jsonl"
printf '{"message":{"id":"m","model":"x","usage":"many"}}\n{"message":{"id":"m","usage":{"input_tokens":1}}}\n' > "$AGENTS/agent-ddd444.jsonl"
u_run --since "$S" builder=aaa111 lander=bbb222 other=ddd444
u_expect_status 0
u_expect_lines 'coordination usage: unknown' 'builder usage: unknown' 'lander usage: unknown' 'other usage: unknown'

# Bytes that aren't text, NUL and a line with no end don't stop the script or hide the readable requests.
u_reset
printf '\377\376\000{"x":1}\n' >> "$SESSION_FILE"
u_req "$SESSION_FILE" msg_i opus-x 1 0 0 0 1
printf '{"message":{"id":"msg_j"' >> "$SESSION_FILE"
u_run --since "$S"
u_expect_status 0
u_expect_lines 'coordination opus-x input=1 cache_write=0 cache_read=0 output=1'

# An argument that isn't <role>=<agent id> is an error, and prints no line.
u_reset
u_req "$SESSION_FILE" msg_k opus-x 1 0 0 0 1
for bad in builder 'builder=' '=aaa111' 'builder=../x' 'bu ilder=aaa111'; do
  u_run --since "$S" "$bad"
  [ "$STATUS" = 1 ] || fail "with the argument '$bad', usage.sh exited $STATUS, expected 1"
  [ ! -s "$OUT" ] || fail "with the argument '$bad', usage.sh printed a line: $(cat "$OUT")"
done
exit 0
