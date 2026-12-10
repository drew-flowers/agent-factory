#!/usr/bin/env bash
# #266: Given a fresh clone with no plugin installed, when a non-interactive Claude Code session starts in it, then the
# factory's skills are available to it. This test runs no claude; the builder proves the session by hand.
# A `claude -p` session in a folder nobody has trusted ignores a repository's extraKnownMarketplaces, but it reads the
# project's skills at .claude/skills/<name>/SKILL.md. So in what a fresh clone holds (the tree at HEAD, as git archive
# writes it, links included), each skills/<name>/SKILL.md is also there, with the same bytes.
source "$(dirname "$0")/../lib/factory.sh"
clone="$FX/clone"
mkdir -p "$clone"
git -C "$ROOT" archive --format=tar HEAD | tar -x -C "$clone" || fail "can't write HEAD's tree to a folder"
n=0
for skill in "$clone"/skills/*/SKILL.md; do
  [ -f "$skill" ] || continue
  n=$((n + 1))
  name="${skill%/SKILL.md}"; name="${name##*/}"
  project="$clone/.claude/skills/$name/SKILL.md"
  [ -f "$project" ] || fail "a fresh clone has no .claude/skills/$name/SKILL.md, so a -p session there lacks $name"
  cmp -s "$skill" "$project" || fail ".claude/skills/$name/SKILL.md differs from skills/$name/SKILL.md"
done
[ "$n" -gt 0 ] || fail "found no skills/<name>/SKILL.md at HEAD"
exit 0
