#!/usr/bin/env bash
# #252: Given a project with a principle skill of its own in .claude/skills/, when a PR of the milestone cites it,
# then it has a row in the table.
# The description may be plain, in double quotes or in single quotes, and the file may have CRLF line endings.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/183-lib.sh"
source "$(dirname "$0")/220-lib.sh"
source "$(dirname "$0")/252-lib.sh"

project_skill keep-it-small 'description: Principle: keep each change small. Use when splitting work.'
project_skill name-the-unit "description: 'Principle: name the unit of each number. Use when writing a number.'"
project_skill log-the-why 'description: "Principle: log why, not what. Use when writing a log line."'
skill="$WORK/.claude/skills/log-the-why/SKILL.md"
sed $'s/$/\r/' "$skill" > "$FX/crlf" || fail "sed"
mv "$FX/crlf" "$skill" || fail "mv"
g commit -q -am "CRLF"
g push -q origin HEAD

m_issue 12 8
m_pr 30 issue-12-a
pr_body 30 'factory-principle: keep-it-small: split the PR; rejected one PR for both.
factory-principle: name-the-unit: seconds in the name; rejected a bare number.'
m_comment 30 101 'factory-principle: keep-it-small: one table per change; rejected both at once.
factory-principle: log-the-why: the reason in the line; rejected the value alone.
factory-principle: fix-root-causes: fixed the parser; rejected a guard.'

run_counts 8
expect_status 0
expect_citations keep-it-small 2
expect_citations name-the-unit 1
expect_citations log-the-why 1
expect_citations fix-root-causes 1
expect_citations total 5
exit 0
