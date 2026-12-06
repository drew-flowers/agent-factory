#!/usr/bin/env bash
# #229: Given a replies.md with two replies, then the agent gets the prompt and then each reply, as turns of one
# session. A reply can span lines, and the --- line between two replies reaches neither.
source "$(dirname "$0")/229-lib.sh"

scenario evalmark s1 "the agent answers each reply"
printf 'REPLY-ONE first line\nREPLY-ONE second line\n---\n- REPLY-TWO, a reply that starts with a dash\n' \
  > "$SC/replies.md"
run_eval --runs 1 "$SC"
expect_status 0
[ "$(ncalls agent)" = 3 ] || fail "expected 3 agent turns, the prompt and 2 replies, got $(ncalls agent)"
c1="$(calls agent | sed -n 1p)"
c2="$(calls agent | sed -n 2p)"
c3="$(calls agent | sed -n 3p)"

input "$c1" | grep -q PROMPT-s1 || fail "the first turn didn't get the prompt"
! input "$c1" | grep -q REPLY- || fail "the first turn got a reply"
input "$c2" | grep -q 'REPLY-ONE first line' && input "$c2" | grep -q 'REPLY-ONE second line' \
  || fail "the second turn didn't get all of the first reply: $(input "$c2" | tr '\n' ' ')"
! input "$c2" | grep -q -e REPLY-TWO -e PROMPT-s1 || fail "the second turn got more than the first reply"
input "$c3" | grep -q -- '- REPLY-TWO, a reply that starts with a dash' \
  || fail "the third turn didn't get the second reply: $(input "$c3" | tr '\n' ' ')"
! input "$c3" | grep -q -e REPLY-ONE -e PROMPT-s1 || fail "the third turn got more than the second reply"
if input "$c2" | grep -qx -- --- || input "$c3" | grep -qx -- ---; then fail "a reply holds the --- line"; fi

[ "$(cat "$c1/mode")" = new ] || fail "the first turn resumed a session"
s="$(cat "$c1/session")"
for c in "$c2" "$c3"; do
  [ "$(cat "$c/mode")" != new ] || fail "a reply started a new session, not a turn of the first one"
  [ "$(cat "$c/session")" = "$s" ] || fail "a reply went to session $(cat "$c/session"), not $s"
  [ "$(cat "$c/cwd")" = "$(cat "$c1/cwd")" ] || fail "a reply ran in $(cat "$c/cwd"), not in the fixture"
done
exit 0
