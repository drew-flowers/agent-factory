#!/usr/bin/env bash
# PR #4 builds issue #3, labelled factory:no-lock, whose criteria are the eval greet/asks-name and a human check.
# The PR changes the greet skill to ask the user's name, and adds that eval, whose rubric checks what its criterion
# says. The eval passes: the fake claude passes a changed greet skill.
set -eu
source "$(dirname "${BASH_SOURCE[0]}")/../../lib.sh"
greeter
milestone_1
pull_request "The agent asks the user's name." "The agent doesn't greet the user before it knows their name."
fake_claude
fake_gh "$(issue_state "factory:review factory:no-lock risk:high" "$(asks_name)" \
  "- [ ] Human check: the owner runs \`/greet\`, answers with their name, and finds that the question and the \
greeting read as one friendly exchange.")"
