#!/usr/bin/env bash
# #661: skills/work-issue/SKILL.md. Step 2: the builder runs each new test alone, with the project's own test
# command, reads why it fails, and fixes each failure other than an assertion of a new test. The step no longer runs
# .factory/check.sh. Step 3: lock-tests.sh runs the check with the tests of the lock, and refuses while anything else
# fails, such as a linter.
source "$(dirname "$0")/../lib/factory.sh"
SKILL="$ROOT/skills/work-issue/SKILL.md"

# step <n>: the text of step <n> of the Workflow.
step() { awk -v a="^$1\\\\. " -v b="^$(($1 + 1))\\\\. " '$0 ~ b { exit } $0 ~ a { on = 1 } on' "$SKILL"; }
# says <n> <words>: step <n> holds the words.
says() { step "$1" | grep -qiF -- "$2" || fail "step $1 doesn't say: $2"; }

says 2 "each new test alone"
says 2 "the project's own test command"
says 2 "why it fails"
says 2 "other than an assertion of a new test"
! step 2 | grep -qF '.factory/check.sh' || fail "step 2 still runs .factory/check.sh"
says 3 "runs the check with the tests of the lock"
says 3 "refuses while anything else fails"
says 3 "linter"
exit 0
