#!/usr/bin/env bash
# #517: counts.sh reads each line of a factory-usage: comment as usage.sh prints it, and sums only the lines that it
# can read. A line it can't read adds nothing, and doesn't stop the part.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/183-lib.sh"
source "$(dirname "$0")/220-lib.sh"
source "$(dirname "$0")/517-lib.sh"

p_prices 'date: 2026-12-01
mod-a input=1 cache_write=1 cache_read=1 output=1'
m_issue 12 8
m_issue 13 8
CR=$'\r'
p_usage 12 1 \
  "builder-12 mod-a input=1 cache_write=2 cache_read=3 output=4$CR" \
  '  lander-12   mod-a  input=10  cache_write=20  cache_read=30  output=40  ' \
  'builder-12 mod-a input=007 cache_write=0 cache_read=0 output=0' \
  'builder-12 mod-a input=-5 cache_write=0 cache_read=0 output=0' \
  'builder-12 mod-a input=1.5 cache_write=0 cache_read=0 output=0' \
  'builder-12 mod-a input=+5 cache_write=0 cache_read=0 output=0' \
  'builder-12 mod-a input=99999999999999999999999 cache_write=0 cache_read=0 output=0' \
  'builder-12 mod-a input=1 cache_write=1' \
  'builder-12 mod-a output=1 input=1 cache_write=1 cache_read=1' \
  'garbage' \
  '' \
  'builder-12 mod-a input=1 cache_write=1 cache_read=1 output=1 extra'
# One line in the first line of the comment, after the mark.
m_comment 13 2 'factory-usage: builder-13 mod-a input=5 cache_write=5 cache_read=5 output=5'
run_counts 8
expect_status 0
p_expect '#12' 'mod-a input=18 cache_write=22 cache_read=33 output=44'
p_expect '#13' 'mod-a input=5 cache_write=5 cache_read=5 output=5'

# Only usage unknown lines, in several comments: the issue is unknown. A coordination line on an issue counts as
# coordination, not as the issue's.
m_issue 14 8
m_comment 14 3 'factory-usage:
builder-14 usage: unknown
coordination usage: unknown'
m_comment 13 4 'factory-usage:
coordination mod-a input=1000000 cache_write=0 cache_read=0 output=0'
run_counts 8
expect_status 0
p_expect '#14' '#14: usage unknown'
p_expect '#13' 'mod-a input=5 cache_write=5 cache_read=5 output=5'
p_expect coordination 'mod-a input=1000000'
exit 0
