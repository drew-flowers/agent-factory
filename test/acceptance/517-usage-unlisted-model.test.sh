#!/usr/bin/env bash
# #517: a model that the prices file doesn't list has its tokens in the line and "unknown" in place of its dollars,
# and the total says "at least" before its dollars.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/183-lib.sh"
source "$(dirname "$0")/220-lib.sh"
source "$(dirname "$0")/517-lib.sh"

p_prices 'date: 2026-12-01
mod-a input=1 cache_write=2 cache_read=0.5 output=5'
m_issue 12 8
m_issue 13 8
p_usage 12 1 'builder-12 mod-a input=1000000 cache_write=0 cache_read=0 output=0' \
  'lander-12 mod-z input=5 cache_write=6 cache_read=7 output=8'
p_usage 13 2 'builder-13 mod-a input=1000000 cache_write=0 cache_read=0 output=0'
run_counts 8
expect_status 0
p_expect '#12' 'mod-z input=5 cache_write=6 cache_read=7 output=8' 'unknown' 'mod-a input=1000000'
p_expect '#13' '\$1\.00'
p_refute '#13' 'unknown'
p_expect total 'at least[^0-9]*\$2\.00' 'mod-z input=5 cache_write=6 cache_read=7 output=8'

exit 0
