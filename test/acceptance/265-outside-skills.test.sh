#!/usr/bin/env bash
# #265: Given the same lines in files outside skills/, such as docs/, .factory/ or test/, then the rule gives no
# finding.
# Also CLAUDE.md, .github/, evals/, a file named skills.md, a folder whose name ends in skills, and a skills/ folder
# that isn't at the checkout's root. When .claude/skills is a link to ../skills, as in this repo, the rule judges
# skills/ once: a line there gives one finding, under skills/, and none under .claude/skills/.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/265-lib.sh"
lines=('See ADR 0030.' 'See adrs/0030-sized.md.' 'Grade it: docs/specs/evals.md.' \
  'See [evals](../../docs/specs/evals.md).')
for f in docs/adrs/0035-x.md docs/specs/factory.md .factory/rules/r.sh .factory/check.sh test/acceptance/1-a.test.sh \
  test/lib/x.sh CLAUDE.md .github/workflows/check.yml evals/work-issue/s/rubric.md skills.md myskills/a/SKILL.md \
  test/skills/a/SKILL.md docs/skills/b.md; do
  fx_file "$f" "${lines[@]}"
done
run_rule
expect_nothing

fx_file skills/a/SKILL.md '# A' 'See ADR 0030.'
mkdir -p "$CO/.claude"
ln -s ../skills "$CO/.claude/skills"
[ -f "$CO/.claude/skills/a/SKILL.md" ] || fail "can't make the link .claude/skills"
run_rule
expect_status 1
expect_finding skills/a/SKILL.md 2
expect_lines 1
exit 0
