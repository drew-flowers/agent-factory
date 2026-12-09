#!/usr/bin/env bash
# #177: Given `SUPPRESSIONS` in `.factory/config`, a comment line that it matches gives no finding.
# This repo's SUPPRESSIONS, then another one, which the rule reads from the checkout it's given. A line that
# SUPPRESSIONS doesn't match gives a finding, and so does every comment when there's no SUPPRESSIONS.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/177-lib.sh"
listed_sh
body="$(printf '%s\n' '#!/usr/bin/env bash' 'set -u' 'f() {' '  # shellcheck disable=SC2086' '  echo $1' \
  '  # keep this one' '  echo done' '}')"
mkdir -p "$CO/.factory"
cp "$ROOT/.factory/config" "$CO/.factory/config"
fx_file "$SH" "$body"
run_rule
expect_status 1
expect_lines 1
expect_finding "$SH" 6

printf '%s\n' 'MAX_LINES=400' "SUPPRESSIONS='keep (this|that) one'" > "$CO/.factory/config"
run_rule
expect_status 1
expect_lines 1
expect_finding "$SH" 4

printf '%s\n' 'MAX_LINES=400' "SUPPRESSIONS=''" > "$CO/.factory/config"
run_rule
expect_status 1
expect_lines 2

rm -f "$CO/.factory/config"
run_rule
expect_status 1
expect_lines 2
exit 0
