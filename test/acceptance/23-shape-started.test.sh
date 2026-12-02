#!/usr/bin/env bash
# #23: Given one issue locked by a lock branch and another locked only by a lock tag, when the command in /shape
# for a started issue runs once for each, then it prints a line each time.
# Given an issue with no lock, when the same command runs, then it prints nothing.
# The command is the git command in the sentence of skills/shape/SKILL.md that says when an issue has started.
source "$(dirname "$0")/../lib/factory.sh"
fx_repo main on
skill="$ROOT/skills/shape/SKILL.md"
line="$(grep -n 'has started' "$skill" | head -1 | cut -d: -f1)"
[ -n "$line" ] || fail "no sentence on when an issue has started"
cmd="$(md_code "$skill" | awk -F '\t' -v n="$line" '$1 == n { sub(/^[^\t]*\t/, ""); print }' | grep -E '^git ' | head -1)"
[ -n "$cmd" ] || fail "that sentence has no git command"
# Issue 5: a lock branch. Issue 6: a lock tag. Issue 7: no lock.
fx_issue_branch 5
fx_write_test 5 'exit 0'
fx_commit_here "Add acceptance tests for #5"
fx_lock_ref branch acceptance/5
fx_issue_branch 6
fx_write_test 6 'exit 0'
fx_commit_here "Add acceptance tests for #6"
fx_lock_ref tag acceptance/6
fresh="$FX/fresh"
git clone -q "$ORIGIN" "$fresh" 2>/dev/null || fail "git clone"
run() { (cd "$fresh" && bash -c "${cmd//<N>/$1}") 2>&1; }
[ -n "$(run 5)" ] || fail "no line for #5, locked by a branch: $cmd"
[ -n "$(run 6)" ] || fail "no line for #6, locked by a tag: $cmd"
[ -z "$(run 7)" ] || fail "a line for #7, which has no lock: $(run 7)"
