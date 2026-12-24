#!/usr/bin/env bash
# #662: skills/work-issue/SKILL.md. Step 5: the builder rebases on the base first, then runs .factory/check.sh. After
# a failure, it runs the failed tests alone until they pass, then runs the check again, and goes on when the whole
# check passes. Step 6: before the builder pushes a fix for a fail verdict, a CI failure or a refusal of the gate, it
# does step 5 again. A rebase on LAND: BEHIND needs no such run.
source "$(dirname "$0")/../lib/factory.sh"
SKILL="$ROOT/skills/work-issue/SKILL.md"

step() { awk -v a="^$1\\\\. " -v b="^$(($1 + 1))\\\\. " '$0 ~ b { exit } $0 ~ a { on = 1 } on' "$SKILL"; }
# says <n> <words>: step <n> holds the words.
says() { step "$1" | grep -qiF -- "$2" || fail "step $1 doesn't say: $2"; }

five="$(step 5 | tr '\n' ' ')"
grep -qE 'git rebase origin/<base>.*\.factory/check\.sh \.' <<<"$five" || fail "step 5 doesn't rebase before the check"
says 5 "run the failed tests alone until they pass"
says 5 "run the whole check again"
says 5 "Go on only when the whole check passes"

says 6 "Before you push a fix for a fail verdict, a CI failure or a refusal of the gate, do step 5 again"
says 6 "This rebase needs no run of step 5"
exit 0
