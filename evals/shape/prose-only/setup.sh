#!/usr/bin/env bash
# greeter, a Claude Code plugin that uses the factory, has one skill, greet, which says "Hello there!" to everyone.
# The request changes only that skill's text. GitHub has no issue and no milestone.
set -eu
source "$(dirname "${BASH_SOURCE[0]}")/../../lib.sh"
greeter
fake_gh '{"issues": {}, "pulls": {}, "comments": {}, "labels": {}, "milestones": []}'
