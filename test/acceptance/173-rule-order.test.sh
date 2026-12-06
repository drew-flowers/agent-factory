#!/usr/bin/env bash
# shellcheck disable=SC2034 # expect_status, from the sourced library, reads STATUS.
# #173: Given rules b.sh and a.sh, then the check runs a.sh first, and its lines come first in the output.
# b.sh is written first, so it's the older file.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/173-lib.sh"
ran="$FX/ran"
fx_rule b.sh "echo b >> '$ran'; echo 'b.sh:1: from b: do b'; exit 1"
sleep 1
fx_rule a.sh "echo a >> '$ran'; echo 'a.sh:1: from a: do a'; exit 1"
run_check
expect_status 1
[ "$(tr '\n' ' ' < "$ran")" = "a b " ] || fail "the rules ran in this order, not a.sh then b.sh: $(cat "$ran")"
la="$(grep -nxF "a.sh: a.sh:1: from a: do a" "$OUT" | head -1 | cut -d: -f1)"
lb="$(grep -nxF "b.sh: b.sh:1: from b: do b" "$OUT" | head -1 | cut -d: -f1)"
[ -n "$la" ] && [ -n "$lb" ] || fail "the output doesn't have both rules' lines"
[ "$la" -lt "$lb" ] || fail "b.sh's line comes before a.sh's"
exit 0
