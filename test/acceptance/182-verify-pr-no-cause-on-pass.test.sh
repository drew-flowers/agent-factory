#!/usr/bin/env bash
# #182: Given skills/verify-pr/SKILL.md, then it says that a pass or a `human` verdict holds no factory-cause: line.
# "Says": one sentence of the file (see 182-lib.sh) names factory-cause, pass and human, and says "no", "not",
# "never", "without" or "nor". Or it says so of each of the two verdicts in a sentence of its own.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/182-lib.sh"
neg='\b(no|not|never|without|nor)\b'
if ! grep -iE 'factory-cause' <<<"$(sentences)" | grep -iE '\bpass\b' | grep -iE '\bhuman\b' | grep -qiE "$neg"; then
  said "that a pass verdict holds no factory-cause: line" 'factory-cause' '\bpass\b' "$neg"
  said "that a human verdict holds no factory-cause: line" 'factory-cause' '\bhuman\b' "$neg"
fi
exit 0
