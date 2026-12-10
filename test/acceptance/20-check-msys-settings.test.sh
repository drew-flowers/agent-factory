#!/usr/bin/env bash
# #20: Given a ready PR and a trunk check that fails if MSYS_NO_PATHCONV or MSYS2_ARG_CONV_EXCL is set, when the
# gate runs with --dry-run and the caller set neither variable, then the output has the line "check: pass".
# Given the same PR and a check that records both variables, and the caller set MSYS_NO_PATHCONV=1, when the gate
# runs with --dry-run, then the check sees MSYS_NO_PATHCONV=1. The same holds for MSYS2_ARG_CONV_EXCL.
# The check sees exactly what the caller set: a variable the caller didn't set stays unset, and an empty value or
# one with spaces and shell characters arrives as it was.
source "$(dirname "$0")/../lib/factory.sh"
fx_repo main on
fx_save repo

fx_check_script main 'if [ -n "${MSYS_NO_PATHCONV+set}" ] || [ -n "${MSYS2_ARG_CONV_EXCL+set}" ]; then
  echo "the check got MSYS_NO_PATHCONV=${MSYS_NO_PATHCONV-} MSYS2_ARG_CONV_EXCL=${MSYS2_ARG_CONV_EXCL-}" >&2; exit 1
fi'
fx_pr 3 7 main
unset MSYS_NO_PATHCONV MSYS2_ARG_CONV_EXCL
fx_gate 7 --dry-run
expect_line "check: pass"

# The check records each variable as "set:<value>" or "unset". A missing record means the check didn't run.
fx_restore repo
seen="$FX/seen"
fx_check_script main "rec() { if [ -n \"\${!1+set}\" ]; then printf 'set:%s\n' \"\${!1}\"; else echo unset; fi; }
{ rec MSYS_NO_PATHCONV; rec MSYS2_ARG_CONV_EXCL; } > $(printf %q "$seen")
exit 0"
fx_pr 3 7 main
fx_save records

# run_case <what the caller exports, as NAME=VALUE lines> <expected record>
run_case() {
  fx_restore records
  ( while IFS= read -r kv; do [ -z "$kv" ] || export "${kv%%=*}=${kv#*=}"; done <<<"$1"
    fx_gate 7 --dry-run
    [ -f "$seen" ] || fail "the check didn't run"
    [ "$(cat "$seen")" = "$2" ] || fail "the check saw:
$(cat "$seen")
expected:
$2"
  ) || { echo "with the caller's settings: $1" >&2; exit 1; }
}
run_case 'MSYS_NO_PATHCONV=1' $'set:1\nunset'
run_case 'MSYS2_ARG_CONV_EXCL=refs/' $'unset\nset:refs/'
run_case $'MSYS_NO_PATHCONV=1\nMSYS2_ARG_CONV_EXCL=refs/' $'set:1\nset:refs/'
run_case 'MSYS_NO_PATHCONV=' $'set:\nunset'
run_case 'MSYS2_ARG_CONV_EXCL=a b;*' $'unset\nset:a b;*'
