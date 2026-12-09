#!/usr/bin/env bash
# #201: Given .factory/rules/comments.sh, then its list holds skills/run-milestone/tools/counts.sh,
# skills/shape/templates/rules/bans.sh and .factory/rules/bans.sh: a comment that no kind allows, at each of those
# paths in a checkout, gives a finding.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/177-lib.sh"
source "$(dirname "$0")/201-lib.sh"
while IFS= read -r f; do
  rm -rf "$CO"; mkdir -p "$CO"
  fx_file "$f" "$PROBE"
  run_rule
  expect_status 1
  expect_finding "$f" 2
  expect_lines 1
done < <(files_201)

rm -rf "$CO"; mkdir -p "$CO"
while IFS= read -r f; do fx_file "$f" "$PROBE"; done < <(files_201)
run_rule
expect_status 1
expect_lines 3
exit 0
