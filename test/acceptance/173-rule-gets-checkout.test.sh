#!/usr/bin/env bash
# shellcheck disable=SC2034 # expect_status, from the sourced library, reads STATUS.
# #173: Given a rule that prints its first argument, when the check runs on a checkout, then the rule prints that
# checkout's path. The check runs from another folder, and the checkout's path has a space in it.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/173-lib.sh"
fx_rule a.sh 'printf "%s\n" "$1"; exit 1'
run_check
p="$(grep '^a\.sh: ' "$OUT" | head -1)"; p="${p#a.sh: }"
[ -n "$p" ] || fail "the rule printed nothing"
case "$p" in /*) ;; *) fail "the rule got a path that isn't absolute: $p" ;; esac
[ "$(cd "$p" 2>/dev/null && pwd -P)" = "$(cd "$CO" && pwd -P)" ] || fail "the rule got $p, not the checkout $CO"
exit 0
