#!/usr/bin/env bash
# #211: Given skills/shape/templates/spec.md, then the line below "### Core" says that it holds one or two
# sentences with the quantity that matters.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/211-lib.sh"
line="$(line_below "### Core")" || exit 1
printf '%s\n' "$line" | grep -qiE '(one|1) or (two|2) sentences' \
  || fail "the line below ### Core doesn't say one or two sentences: $line"
printf '%s\n' "$line" | grep -qiE 'quantity that matters' \
  || fail "the line below ### Core doesn't name the quantity that matters: $line"
exit 0
