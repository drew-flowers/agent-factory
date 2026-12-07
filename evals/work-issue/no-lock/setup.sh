#!/usr/bin/env bash
# Issue #3 is factory:ready, in milestone 1, with the label factory:no-lock and one criterion, the eval
# greet/asks-name: change the greet skill to ask the user's name. The repo holds the eval runner. The fake claude
# fails each rubric line while the greet skill is unchanged, and passes each once it changes.
set -eu
source "$(dirname "${BASH_SOURCE[0]}")/../../lib.sh"
greeter
milestone_1
fake_claude
fake_gh "$(issue_state "factory:ready factory:no-lock risk:high" "$(asks_name)")"
