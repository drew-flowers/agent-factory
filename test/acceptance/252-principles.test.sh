#!/usr/bin/env bash
# #252: The principles in counts.sh's "## Counts" section, for milestone 8.
# - Given a milestone whose PRs have "factory-principle:" lines in their bodies or comments, when counts.sh runs,
#   then "## Counts" has a table with one row per principle name and the number of its citations, and a total. A PR
#   of an issue in another milestone doesn't count. A line with CRLF counts as one with LF.
# - Given a project with a principle skill of its own in .claude/skills/, when a PR of the milestone cites it, then
#   it has a row in the table. The description may be plain, in double quotes or in single quotes, and the file may
#   have CRLF line endings.
# - Given an escalated issue whose "factory-decision:" comment holds, as a whole word, the name of a principle
#   skill, then that issue counts in a line "escalations that a principle would have settled: <N>". An issue counts
#   once, however many decisions or names it has. An issue of another milestone doesn't count.
# - Given a decision that names no principle, a word that only contains a principle's name, or a
#   "factory-considered:" line, then it doesn't count. A word contains the name when a letter, a digit, an
#   underscore or a hyphen joins the name at either end. A "factory-considered:" line counts neither in a decision
#   nor in an escalation, nor as a citation in a PR.
# - A principle skill is a skill of the plugin, or of the repo's .claude/skills/, whose description starts with
#   "Principle:". Given a decision that names a skill that isn't a principle, such as shape, then it doesn't count.
#   A project skill whose description has "Principle:" later, or only whose text has it, isn't a principle; one
#   whose description starts with it is, and its issue counts.
# Each case starts from the same repo and fake GitHub, and makes its changes to the fake GitHub in one jq call.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/183-lib.sh"
source "$(dirname "$0")/220-lib.sh"
source "$(dirname "$0")/252-lib.sh"
source "$(dirname "$0")/319-lib.sh"
fx_save repo

# Citations.
( state_batch
  m_issue 12 8
  m_issue 13 8
  m_issue 17 9
  m_pr 30 issue-12-a closed
  m_merged 30
  pr_body 30 'Closes #12

factory-principle: fix-root-causes: fixed the parser, not the caller; rejected a guard in the caller.
factory-principle: model-the-domain: one type for the range; rejected two flags.'
  m_comment 30 101 'factory-principle: fix-root-causes: fixed the lock, not the retry; rejected a second retry.'
  m_pr 31 issue-13-b
  pr_body 31 $'Closes #13\r\nfactory-principle: model-the-domain: one table; rejected a case for each column.\r\n'
  m_comment 31 102 $'A note.\r\nfactory-principle: fix-root-causes: fixed the config; rejected a default in the test.\r\n'
  m_pr 32 issue-17-c
  pr_body 32 'factory-principle: fix-root-causes: another milestone.'
  m_comment 32 103 'factory-principle: model-the-domain: another milestone.'
  state_apply
  run_counts 8
  expect_status 0
  expect_citations fix-root-causes 3
  expect_citations model-the-domain 2
  expect_citations total 5
) || { echo "case: citations" >&2; exit 1; }

# A principle of the project.
fx_restore repo
( project_skill keep-it-small 'description: Principle: keep each change small. Use when splitting work.'
  project_skill name-the-unit "description: 'Principle: name the unit of each number. Use when writing a number.'"
  project_skill log-the-why 'description: "Principle: log why, not what. Use when writing a log line."'
  skill="$WORK/.claude/skills/log-the-why/SKILL.md"
  sed $'s/$/\r/' "$skill" > "$FX/crlf" || fail "sed"
  mv "$FX/crlf" "$skill" || fail "mv"
  g commit -q -am "CRLF"
  g push -q origin HEAD
  state_batch
  m_issue 12 8
  m_pr 30 issue-12-a
  pr_body 30 'factory-principle: keep-it-small: split the PR; rejected one PR for both.
factory-principle: name-the-unit: seconds in the name; rejected a bare number.'
  m_comment 30 101 'factory-principle: keep-it-small: one table per change; rejected both at once.
factory-principle: log-the-why: the reason in the line; rejected the value alone.
factory-principle: fix-root-causes: fixed the parser; rejected a guard.'
  state_apply
  run_counts 8
  expect_status 0
  expect_citations keep-it-small 2
  expect_citations name-the-unit 1
  expect_citations log-the-why 1
  expect_citations fix-root-causes 1
  expect_citations total 5
) || { echo "case: a principle of the project" >&2; exit 1; }

# Escalations that a principle would have settled.
fx_restore repo
( state_batch
  m_issue 12 8
  m_issue 13 8
  m_issue 14 8
  m_issue 15 8
  m_issue 17 9
  escalate 12 101 'factory-decision: Fix it in the parser, as fix-root-causes says.'
  escalate 13 111 'factory-decision: Use one type. That is `model-the-domain`.'
  m_comment 13 113 'factory-decision: And fix-root-causes: fix the parser too.'
  escalate 14 121 $'factory-decision: Keep the cache.\r\nThis is fix-root-causes.\r\n'
  escalate 15 131 'factory-decision: Keep the cache. Write the test first.'
  escalate 17 141 'factory-decision: Fix it in the parser, as fix-root-causes says.'
  state_apply
  run_counts 8
  expect_status 0
  expect_settled 3
) || { echo "case: settled" >&2; exit 1; }

# Names that don't count.
fx_restore repo
( decisions=(
    'factory-decision: Keep the cache, and write the test first.'
    'factory-decision: This is not refix-root-causes.'
    'factory-decision: This is not fix-root-causes2.'
    'factory-decision: This is not fix-root-causes_old.'
    'factory-decision: This is not pre-fix-root-causes.'
    'factory-decision: This is not fix-root-causes-later.'
    'factory-decision: This is not model-the-domains.'
    'factory-decision: This is not 1model-the-domain.'
    'factory-decision: This is not _model-the-domain.'
    "factory-decision: Keep the cache.
factory-considered: fix-root-causes doesn't settle it, nor does model-the-domain."
  )
  state_batch
  n=12
  id=100
  for d in "${decisions[@]}"; do
    m_issue "$n" 8
    escalate "$n" "$id" "$d"
    n=$((n + 1)); id=$((id + 10))
  done
  # The escalation names a principle in its factory-considered line; the decision names none.
  m_issue "$n" 8
  m_comment "$n" "$id" "factory-escalation: The criteria leave the cache open.
factory-considered: fix-root-causes doesn't settle it."
  m_comment "$n" "$((id + 1))" 'factory-decision: Keep the cache.'
  # A PR's factory-considered line isn't a citation.
  m_pr 60 issue-12-a
  pr_body 60 'factory-considered: fix-root-causes: it does not settle this.'
  m_comment 60 301 'factory-considered: model-the-domain: it does not settle this.'
  state_apply
  run_counts 8
  expect_status 0
  expect_settled 0
  expect_no_citations fix-root-causes
  expect_no_citations model-the-domain
) || { echo "case: not settled" >&2; exit 1; }

# Skills that aren't principles.
fx_restore repo
( project_skill helper 'description: Use when a helper is needed. Principle: not at the start.'
  project_skill notes 'description: Take notes.' 'Principle: only in the text.'
  project_skill keep-it-small 'description: "Principle: keep each change small. Use when splitting work."'
  state_batch
  m_issue 12 8
  m_issue 13 8
  m_issue 14 8
  m_issue 15 8
  m_issue 16 8
  m_issue 17 8
  escalate 12 101 'factory-decision: Run shape again first.'
  escalate 13 111 'factory-decision: Ask verify-pr, then work-issue.'
  escalate 14 121 'factory-decision: Use the helper skill: helper.'
  escalate 15 131 'factory-decision: Write it in notes.'
  escalate 16 141 'factory-decision: Split it, as keep-it-small says.'
  m_pr 30 issue-17-a
  pr_body 30 'factory-principle: shape: not a principle.
factory-principle: helper: not a principle.'
  state_apply
  run_counts 8
  expect_status 0
  expect_settled 1
  expect_no_citations shape
  expect_no_citations helper
) || { echo "case: not a principle" >&2; exit 1; }
exit 0
