#!/usr/bin/env bash
# #517: with no factory-usage: comment on any issue of the milestone, counts.sh prints no "### Usage" part, and the
# rest of its output is the same as with one.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/183-lib.sh"
source "$(dirname "$0")/220-lib.sh"
source "$(dirname "$0")/517-lib.sh"

p_prices 'date: 2026-12-01
mod-a input=1 cache_write=2 cache_read=0.5 output=5'
m_issue 12 8
m_issue 13 8
# A comment that doesn't start with the mark isn't a usage comment, and nor is one on an issue of another milestone.
m_comment 12 1 ' factory-usage:
builder-12 mod-a input=1 cache_write=1 cache_read=1 output=1'
m_comment 13 2 'See the factory-usage: comment.
builder-13 mod-a input=1 cache_write=1 cache_read=1 output=1'
m_issue 20 9
p_usage 20 3 'builder-20 mod-a input=1 cache_write=1 cache_read=1 output=1'
run_counts 8
expect_status 0
! grep -q '^### Usage' "$OUT" || fail "a Usage part with no usage comment"
cp "$OUT" "$FX/without"

p_usage 12 4 'builder-12 mod-a input=1 cache_write=1 cache_read=1 output=1'
run_counts 8
expect_status 0
grep -q '^### Usage' "$OUT" || fail "no Usage part with a usage comment"
awk '/^### Usage[ \t]*$/ {exit} NF {for (; blank > 0; blank--) print ""; print; next} {blank++}' "$OUT" > "$FX/before"
awk 'NF {for (; blank > 0; blank--) print ""; print; next} {blank++}' "$FX/without" | diff - "$FX/before" >/dev/null \
  || fail "the output before the Usage part differs from the output with no usage comment"
exit 0
