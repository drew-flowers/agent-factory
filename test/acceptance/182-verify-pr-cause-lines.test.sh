#!/usr/bin/env bash
# #182: Given skills/verify-pr/SKILL.md, then it says that a fail verdict's comment holds one line
# "factory-cause: <cause>" for each finding, each on a line of its own, before the verdict line.
# "Says": one paragraph of the file (see 182-lib.sh) names "factory-cause: <cause>", a fail verdict, each finding,
# and puts the cause lines before (or above) the verdict line. A sentence that names factory-cause also says that
# each cause line is a line of its own (or on its own line).
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/182-lib.sh"
grep -qF 'factory-cause: <cause>' "$VERIFY_PR" || fail "verify-pr doesn't name the line 'factory-cause: <cause>'"
said -p "that a fail verdict's comment holds a factory-cause line for each finding, before the verdict line" \
  'factory-cause: <cause>' '\bfail' '(each|every|per) finding' \
  '(before|above|ahead of|precede[sd]?)[^.]*verdict line'
said "that each factory-cause line is a line of its own" \
  'factory-cause' '(line of its own|own line|lines of their own)'
exit 0
