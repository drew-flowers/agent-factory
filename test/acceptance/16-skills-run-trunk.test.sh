#!/usr/bin/env bash
# #16: Each of the shape, run-milestone, work-issue and bug skills has a command in its SKILL.md that runs
# trunk.sh. Given CLAUDE_SKILL_DIR is the skill's folder, the path in that command names a file that exists.
# A command is code (backticks or a fenced block) that runs a path starting at CLAUDE_SKILL_DIR and ending in
# trunk.sh, as a command word or through bash or sh. Every such command must name a file that exists.
source "$(dirname "$0")/../lib/factory.sh"
for skill in shape run-milestone work-issue bug; do
  dir="$ROOT/skills/$skill"
  [ -f "$dir/SKILL.md" ] || fail "no skills/$skill/SKILL.md"
  paths="$(md_code "$dir/SKILL.md" | cut -f2- | python3 -c '
import re, sys
run = re.compile(r"""(?:^|[;&|(]|\$\(|\b(?:bash|sh)[ \t]+)[ \t]*["'"'"']?(?:\$\{CLAUDE_SKILL_DIR\}|\$CLAUDE_SKILL_DIR(?![A-Za-z0-9_]))(/[^\s"'"'"'`);|&]*?trunk\.sh)(?![A-Za-z0-9_.-])""")
for line in sys.stdin:
    for m in run.finditer(line):
        print(m.group(1))
')"
  [ -n "$paths" ] || fail "skills/$skill/SKILL.md has no command that runs \${CLAUDE_SKILL_DIR}/.../trunk.sh"
  while IFS= read -r p; do
    [ -f "$dir$p" ] || fail "skills/$skill/SKILL.md runs \${CLAUDE_SKILL_DIR}$p, which doesn't exist"
  done <<<"$paths"
done
