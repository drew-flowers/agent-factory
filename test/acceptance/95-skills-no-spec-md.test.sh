#!/usr/bin/env bash
# #95: Given the SKILL.md of work-issue, verify-pr, bug, run-milestone and lab, and
# skills/shape/templates/CLAUDE-factory.md, then none mentions SPEC.md.
source "$(dirname "$0")/../lib/factory.sh"
for f in skills/work-issue/SKILL.md skills/verify-pr/SKILL.md skills/bug/SKILL.md skills/run-milestone/SKILL.md \
  skills/lab/SKILL.md skills/shape/templates/CLAUDE-factory.md; do
  [ -f "$ROOT/$f" ] || fail "$f doesn't exist"
  ! grep -qF "SPEC.md" "$ROOT/$f" || fail "$f mentions SPEC.md"
done
exit 0
