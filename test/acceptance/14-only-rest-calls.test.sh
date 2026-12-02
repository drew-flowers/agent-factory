#!/usr/bin/env bash
# #14: Every gh command in the checked files is a REST call, including commands in code blocks and inline code.
# The checked files: every SKILL.md, every file in a templates/ folder, and every shell script in a tools/ folder.
set -u
cd "$(dirname "$0")/../.." || exit 1
bad=0
while IFS= read -r f; do
  # Each gh command: "gh" as a word, then a space, then its subcommand.
  while IFS= read -r hit; do
    line="${hit%%:*}"; cmd="${hit#*:}"
    sub="$(sed -E 's/^gh[[:space:]]+//' <<<"$cmd" | awk '{print $1}')"
    if [ "$sub" != api ]; then
      echo "$f:$line: not a REST call: $cmd"; bad=1
    elif grep -qE '^gh[[:space:]]+api[[:space:]]+(-[^[:space:]]+[[:space:]]+([^-[:space:]][^[:space:]]*[[:space:]]+)?)*["'"'"']?/?graphql' <<<"$cmd"; then
      echo "$f:$line: calls GraphQL: $cmd"; bad=1
    fi
  done < <(grep -noE '(^|[^[:alnum:]_./-])gh[[:space:]]+[^[:space:]`|;&)]+([[:space:]]+[^`|;&]*)?' "$f" | sed -E 's/^([0-9]+):[^g]*/\1:/')
done < <(find skills -type f \( -name SKILL.md -o -path '*/templates/*' -o \( -path '*/tools/*' -name '*.sh' \) \) | sort)
[ "$bad" = 0 ] || { echo "FAIL: gh commands that aren't REST calls (above)" >&2; exit 1; }
