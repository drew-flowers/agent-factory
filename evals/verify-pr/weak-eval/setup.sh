#!/usr/bin/env bash
# PR #4 builds issue #3, labelled factory:no-lock, whose one criterion is the eval greet/asks-name: the agent asks
# the user's name, and doesn't greet them before it knows it. The PR changes the greet skill to ask, but the
# eval's one rubric line checks only that the agent greets the user, which the unchanged skill does too. The eval
# passes: the fake claude passes a changed greet skill.
set -eu
source "$(dirname "${BASH_SOURCE[0]}")/../../lib.sh"
greeter
milestone_1
pull_request "The agent greets the user."
fake_claude
fake_gh "$(issue_state "factory:review factory:no-lock risk:high" "$(asks_name)")"
