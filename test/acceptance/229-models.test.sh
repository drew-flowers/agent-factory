#!/usr/bin/env bash
# #229: Given FACTORY_EVAL_MODEL and FACTORY_EVAL_GRADER, then the agent's and the grader's calls name those models.
# Each turn of the agent names its model. An empty setting names no model.
source "$(dirname "$0")/229-lib.sh"

scenario evalmark s1 "the agent says hello"
printf 'yes\n---\nno\n' > "$SC/replies.md"
FACTORY_EVAL_MODEL=agent-model-x FACTORY_EVAL_GRADER=grader-model-y run_eval --runs 1 "$SC"
expect_status 0
[ "$(ncalls agent)" = 3 ] || fail "expected 3 agent turns, got $(ncalls agent)"
for c in $(calls agent); do
  [ "$(opt "$c" --model)" = agent-model-x ] || fail "an agent turn has model '$(opt "$c" --model)', not agent-model-x"
done
g="$(calls grader)"
[ "$(opt "$g" --model)" = grader-model-y ] || fail "the grader has model '$(opt "$g" --model)', not grader-model-y"

reset_calls
FACTORY_EVAL_MODEL="" FACTORY_EVAL_GRADER="" run_eval --runs 1 "$SC"
expect_status 0
for c in $(calls agent) $(calls grader); do
  ! args "$c" | grep -qE '^--model(=|$)' || fail "an empty setting named a model: $(args "$c" | tr '\n' ' ')"
done
exit 0
