#!/usr/bin/env bash
# usage.sh past the #516 acceptance tests: the forms of --since, and the newest session.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/../acceptance/516-lib.sh"
u_reset
u_req "$SESSION_FILE" msg_a opus-x 1 0 0 0 1 2026-12-17T09:59:59.999Z
u_req "$SESSION_FILE" msg_b opus-x 10 0 0 0 10 2026-12-17T10:00:00.000Z
u_req "$SESSION_FILE" msg_c opus-x 100 0 0 0 100 2026-12-17T12:00:00+02:00

# The same time, in three forms: with Z, with an offset, and with no zone (UTC).
for since in 2026-12-17T10:00:00Z 2026-12-17T12:00:00+02:00 2026-12-17T10:00:00; do
  u_run --since "$since"
  u_expect_status 0
  u_expect_lines 'coordination opus-x input=110 cache_write=0 cache_read=0 output=110'
done

# A time after every request leaves nothing to read.
u_run --since 2026-12-18T00:00:00Z
u_expect_status 0
u_expect_lines 'coordination usage: unknown'

# A time that isn't a time, or no time, is an error.
for since in '' now 10 '2026-13-01T00:00:00Z'; do
  u_run --since "$since"
  [ "$STATUS" = 1 ] || fail "with --since '$since', usage.sh exited $STATUS, expected 1"
done
u_run
[ "$STATUS" = 1 ] || fail "with no arguments, usage.sh exited $STATUS, expected 1"

# The session is the newest transcript: an older one is not read.
u_reset
u_req "$PROJ/older.jsonl" msg_o opus-x 5 0 0 0 5
touch -d '2020-01-01' "$PROJ/older.jsonl"
u_req "$SESSION_FILE" msg_n opus-x 1 0 0 0 1
u_run --since 2026-12-17T00:00:00Z
u_expect_lines 'coordination opus-x input=1 cache_write=0 cache_read=0 output=1'
exit 0
