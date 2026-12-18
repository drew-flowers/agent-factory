#!/usr/bin/env bash
# #517: counts.sh prints a "### Usage" part after its other parts: a line for each issue, lowest number first, then
# "coordination" and "total". Each gives the tokens of each model, and dollars from the plugin's prices file.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/183-lib.sh"
source "$(dirname "$0")/220-lib.sh"
source "$(dirname "$0")/517-lib.sh"

p_prices 'date: 2026-12-01
mod-a input=1 cache_write=2 cache_read=0.5 output=5
mod-b input=10 cache_write=0 cache_read=0 output=0'
m_issue 14 8
m_issue 12 8
m_issue 13 8
m_pr 30 issue-12-counts closed
m_fail 30 1
m_fail 30 2
p_usage 12 10 \
  'builder-12 mod-a input=1000000 cache_write=2000000 cache_read=4000000 output=1000000' \
  'lander-12 mod-a input=1000000 cache_write=0 cache_read=0 output=0' \
  'coordination mod-a input=0 cache_write=0 cache_read=0 output=2000000'
p_usage 12 11 'builder-12 mod-b input=300000 cache_write=0 cache_read=0 output=0'
p_usage 13 12 'builder-13 usage: unknown'
run_counts 8
expect_status 0

# The part is after each other part of the output.
last="$(grep -n '^#\{2,3\} ' "$OUT" | tail -n 1)"
case "$last" in *'### Usage'*) ;; *) fail "the Usage part isn't last: $last" ;; esac

# Issues by number, then coordination, then the total.
order="$(p_part | grep -oE '^(- )?\*{0,2}(#[0-9]+|coordination|total)\*{0,2}:' | tr -d '*- :' | tr '\n' ' ')"
[ "$order" = '#12 #13 #14 coordination total ' ] || fail "the lines are in this order: $order"

# Issue 12 sums its roles and its runs, not coordination; one model after another; dollars; fail verdicts.
p_expect '#12' 'mod-a input=2000000 cache_write=2000000 cache_read=4000000 output=1000000' \
  'mod-b input=300000 cache_write=0 cache_read=0 output=0' '\$13\.00' '\$3\.00' '\$16\.00' 'fail verdicts?[: ]+2'
p_refute '#12' 'output=3000000'
p_expect coordination 'mod-a input=0 cache_write=0 cache_read=0 output=2000000' '\$10\.00'
p_expect total 'mod-a input=2000000 cache_write=2000000 cache_read=4000000 output=3000000' \
  'mod-b input=300000' '\$26\.00'
p_refute total 'at least'
# An issue whose usage is unknown, or that has no usage comment.
p_expect '#13' 'usage unknown'
p_expect '#14' 'usage unknown'
exit 0
