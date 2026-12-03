#!/usr/bin/env bash
# #60: Given the skills under skills/, no file says "lock branch", and verify-pr, work-issue and shape name lock
# tags as the lock.
# "Says": in any case, and the plural. The issue puts lock-tests.sh out of scope, because it locks with branches
# until the last issue of the milestone, so this test skips that one file. "Name lock tags": each skill says
# "lock tag" and none tells the reader to fetch or list refs/heads/acceptance.
source "$(dirname "$0")/../lib/factory.sh"
found="$(grep -rniE 'lock[- ]branch' "$ROOT/skills" | grep -v '^[^:]*/skills/work-issue/tools/lock-tests\.sh:' || true)"
[ -z "$found" ] || fail "these lines say \"lock branch\": $found"
for s in verify-pr work-issue shape; do
  f="$ROOT/skills/$s/SKILL.md"
  grep -qiE 'lock tags?' "$f" || fail "skills/$s/SKILL.md doesn't name lock tags"
  grep -nE 'refs/heads/acceptance' "$f" && fail "skills/$s/SKILL.md reads lock branches"
done
exit 0
