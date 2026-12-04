#!/usr/bin/env bash
# #71: Given a PR whose check exits 0, when the gate runs the check, then FACTORY_RESULTS names a file outside the
# checkout. The file didn't exist before the check ran.
# The trunk's check records what it was given, then reports every file under test/ as passed. "Outside the
# checkout": the path isn't inside the folder the check gets as $1, compared after resolving symlinks.
source "$(dirname "$0")/../lib/factory.sh"
fx_repo main on
fx_check_script main "{ printf '%s\n' \"\${FACTORY_RESULTS-unset}\" \"\$(cd \"\$1\" && pwd -P)\"
  if [ -e \"\${FACTORY_RESULTS:-/nonexistent}\" ]; then echo existed; else echo new; fi; } > '$FX/probe'
$FX_PASS_ALL
exit 0"
fx_pr 5 9
fx_gate 9
expect_status 0
[ -f "$FX/probe" ] || fail "the check didn't run"
path="$(sed -n 1p "$FX/probe")"; co="$(sed -n 2p "$FX/probe")"; was="$(sed -n 3p "$FX/probe")"
[ "$path" != unset ] && [ -n "$path" ] || fail "the gate didn't set FACTORY_RESULTS"
dir="$(cd "$(dirname "$path")" 2>/dev/null && pwd -P)" || dir="$(dirname "$path")"
case "$dir/" in "$co"/*) fail "FACTORY_RESULTS is inside the checkout: $path" ;; esac
[ "$was" = new ] || fail "the results file existed before the check ran: $path"
exit 0
