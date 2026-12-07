#!/usr/bin/env bash
# #249: Given the template .factory/config and this repo's .factory/config, then PROTECTED matches
# docs/principles.md, and still matches each path that it matches today.
# "The template .factory/config" is skills/shape/templates/config. PROTECTED is read as the gate reads it, by
# evaluating the file, and matches a path as the gate matches it, with grep -E. "Each path that it matches today":
# the paths below, which both files' PROTECTED matched before #249: the factory's own files, a name with spaces, a
# name that starts with a dash, and a name that isn't ASCII.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/249-lib.sh"
today=(
  .factory/config
  .factory/check.sh
  .factory/bans
  .factory/rules/bans.sh
  .factory/CLAUDE.md
  .factory/docs/principles.md
  .factory/-x
  .claude/settings.json
  .claude/hooks/lock-acceptance.sh
  ".claude/a b/c d.md"
  .claude/ünïcode.md
  CLAUDE.md
)
for config in "$ROOT/skills/shape/templates/config" "$ROOT/.factory/config"; do
  [ -f "$config" ] || fail "no $config"
  pattern="$(protected_of "$config")"
  [ -n "$pattern" ] || fail "$config sets no PROTECTED"
  for path in docs/principles.md "${today[@]}"; do
    grep -qE -- "$pattern" <<<"$path" || fail "PROTECTED in $config doesn't match: $path"
  done
done
exit 0
