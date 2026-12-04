#!/usr/bin/env bash
# #34: Given skills/shape/SKILL.md, when mdcode.py reads it, then the output includes the lines of the fenced block
# that step 7's list indents.
# That block creates the GitHub milestone. Its one line is the gh api call that posts to milestones, and its
# output line has the source line's number.
source "$(dirname "$0")/../lib/factory.sh"
f="$ROOT/skills/shape/SKILL.md"
n="$(grep -nF 'gh api "repos/{owner}/{repo}/milestones" -f title=' "$f" | head -n 1 | cut -d: -f1)"
[ -n "$n" ] || fail "setup: step 7 has no gh api call that creates a milestone"
sed -n "$((n - 1))p" "$f" | grep -qE '^ {4,8}```' || fail "setup: line $n isn't the first line of an indented block"
out="$(md_code "$f")"
grep -qE "^$n	.*gh api \"repos/\{owner\}/\{repo\}/milestones\" -f title=\"<title>\"" <<<"$out" \
  || fail "mdcode.py doesn't print line $n of step 7's block"
exit 0
