#!/usr/bin/env bash
# #20: Given a ready PR and a trunk check that fails if MSYS_NO_PATHCONV or MSYS2_ARG_CONV_EXCL is set, when
# the gate runs with --dry-run and the caller set neither variable, then the output has the line "check: pass".
source "$(dirname "$0")/../lib/factory.sh"
fx_repo main on
fx_check_script main 'if [ -n "${MSYS_NO_PATHCONV+set}" ] || [ -n "${MSYS2_ARG_CONV_EXCL+set}" ]; then
  echo "the check got MSYS_NO_PATHCONV=${MSYS_NO_PATHCONV-} MSYS2_ARG_CONV_EXCL=${MSYS2_ARG_CONV_EXCL-}" >&2; exit 1
fi'
fx_pr 3 7 main
unset MSYS_NO_PATHCONV MSYS2_ARG_CONV_EXCL
fx_gate 7 --dry-run
expect_line "check: pass"
