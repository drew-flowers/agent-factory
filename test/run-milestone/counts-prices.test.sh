#!/usr/bin/env bash
# The plugin's own prices file prices each model that the factory's sessions and subagents run on, by the name that
# their transcripts give it, so that counts.sh gives their dollars and not "unknown".
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/../acceptance/183-lib.sh"
source "$(dirname "$0")/../acceptance/220-lib.sh"
source "$(dirname "$0")/../acceptance/517-lib.sh"

m_issue 12 8
p_usage 12 10 \
  'builder-12 claude-opus-5-5 input=1000000 cache_write=1000000 cache_read=1000000 output=1000000' \
  'verifier-12 claude-sonnet-5-5 input=1000000 cache_write=1000000 cache_read=1000000 output=1000000' \
  'coordination claude-opus-5-5 input=1000000 cache_write=0 cache_read=0 output=0'
run_counts 8
expect_status 0
for label in '#12' coordination total; do
  p_refute "$label" 'unknown'
  p_refute "$label" 'at least'
  p_refute "$label" '\$0\.00'
  p_expect "$label" '\$[0-9]+\.[0-9]{2}'
done
exit 0
