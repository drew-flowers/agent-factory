#!/usr/bin/env bash
# #629: the plugin's own prices file gives dollars for the models that the factory uses now, so the usage lines of
# the milestone PR give neither "unknown" nor "at least" for them.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/183-lib.sh"
source "$(dirname "$0")/220-lib.sh"
source "$(dirname "$0")/517-lib.sh"

m_issue 12 8
p_usage 12 10 \
  'lander-12 claude-opus-5-6 input=1000000 cache_write=1000000 cache_read=1000000 output=1000000' \
  'builder-12 claude-sonnet-5-6 input=1000000 cache_write=1000000 cache_read=1000000 output=1000000'
run_counts 8
expect_status 0
for label in '#12' total; do
  p_refute "$label" 'unknown'
  p_refute "$label" 'at least'
  p_refute "$label" '\$0\.00'
  p_expect "$label" '; \$[0-9]+\.[0-9]{2}$'
done
exit 0
