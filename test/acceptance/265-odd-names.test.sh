#!/usr/bin/env bash
# #265: File names with spaces or a leading dash are read like any other: each gives its finding, under its own
# name.
# Also a folder with a leading dash, a name that is only spaces around a word, and names with glob characters and a
# backslash.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/265-lib.sh"
names=('skills/a b/c d.md' 'skills/a/-x.md' 'skills/-lead/--y.sh' 'skills/a/ sp .md' 'skills/a/[x]*?.md' \
  'skills/a/back\slash.md' 'skills/-n/-e')
for f in "${names[@]}"; do fx_file "$f" 'Text.' 'See ADR 0030.'; done
run_rule
expect_status 1
for f in "${names[@]}"; do expect_finding "$f" 2; done
expect_lines "${#names[@]}"
exit 0
