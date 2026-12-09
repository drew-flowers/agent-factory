#!/usr/bin/env bash
# #323: Given a bash3.2 on PATH and scripts that bash 3.2 parses, then the parse step passes: the check passes, says
# nothing of bash 3.2 for any script, and doesn't say it skipped the parse. The bash3.2 on PATH parsed each script.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/323-lib.sh"
fx_good_scripts
run_check rec32
expect_status 0
for good in test/good.test.sh "test/with space.test.sh" bin/tool.sh; do
  [ -z "$(lines_naming "$good")" ] || fail "an output line names $good, which bash 3.2 parses: $(lines_naming "$good")"
done
if grep -i 'skip' "$OUT" | grep -qF 'bash 3.2'; then fail "with a bash3.2 on PATH, the check says it skipped the parse"; fi
for f in test/good.test.sh "test/with space.test.sh" bin/tool.sh; do
  grep -qF -- "$f" "$FX/parsed" || fail "bash3.2 didn't parse $f. It parsed: $(cat "$FX/parsed")"
done
exit 0
