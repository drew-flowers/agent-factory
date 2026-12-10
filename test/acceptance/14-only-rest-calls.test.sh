#!/usr/bin/env bash
# #14: Every gh command in the checked files is a REST call, including commands in code blocks and inline code.
# The checked files: every SKILL.md, every file in a templates/ folder, and every shell script in a tools/ folder.
# One grep finds the commands in every checked file, and the shell reads each one.
set -u
cd "$(dirname "$0")/../.." || exit 1
files=()
while IFS= read -r f; do files+=("$f"); done < <(find skills -type f \( -name SKILL.md -o -path '*/templates/*' -o \( -path '*/tools/*' -name '*.sh' \) \) | sort)
[ ${#files[@]} -gt 0 ] || { echo "FAIL: no files to check" >&2; exit 1; }
graphql='^gh[[:space:]]+api[[:space:]]+(-[^[:space:]]+[[:space:]]+([^-[:space:]][^[:space:]]*[[:space:]]+)?)*["'"'"']?/?graphql'
bad=0
# Each gh command: "gh" as a word, then a space, then its subcommand. grep prints <file>, a NUL, then <line>:<match>.
while IFS= read -r -d '' f && IFS= read -r hit; do
  line="${hit%%:*}"; cmd="${hit#*:}"
  pre="${cmd%%g*}"; cmd="${cmd#"$pre"}"
  rest="$cmd"
  if [[ "$rest" =~ ^gh[[:space:]]+(.*)$ ]]; then rest="${BASH_REMATCH[1]}"; fi
  sub=""; read -r sub _ <<<"$rest"
  if [ "$sub" != api ]; then
    echo "$f:$line: not a REST call: $cmd"; bad=1
  elif [[ "$cmd" =~ $graphql ]]; then
    echo "$f:$line: calls GraphQL: $cmd"; bad=1
  fi
done < <(grep -HnoE --null '(^|[^[:alnum:]_./-])gh[[:space:]]+[^[:space:]`|;&)]+([[:space:]]+[^`|;&]*)?' -- "${files[@]}")
[ "$bad" = 0 ] || { echo "FAIL: gh commands that aren't REST calls (above)" >&2; exit 1; }
