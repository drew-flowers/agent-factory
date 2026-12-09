#!/usr/bin/env bash
# #180: A relative FACTORY_RESULTS path is the caller's: .factory/check.sh, run from one folder on a checkout in
# another, writes the results under the caller's folder, and nothing in the checkout.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/180-lib.sh"
fx180_checkout
mkdir -p "$FX/caller/out"
(cd "$FX/caller" && FACTORY_RESULTS=out/results bash "$CHECK" "$CO") > "$OUT" 2>&1 || fail "the check failed"
[ -f "$FX/caller/out/results" ] || fail "no results under the caller's folder"
grep -qxF "pass test/a.test.sh" "$FX/caller/out/results" || fail "the results have no pass line for the test:
$(cat "$FX/caller/out/results")"
[ ! -e "$CO/out" ] || fail "the check wrote the results in the checkout"
exit 0
