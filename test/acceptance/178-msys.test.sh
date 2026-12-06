#!/usr/bin/env bash
# #178: Each of merge-gate.sh and trunk.sh exports MSYS_NO_PATHCONV=1 and MSYS2_ARG_CONV_EXCL='*' before its first
# git command, so the bash of Git for Windows doesn't rewrite a ref:path argument into a Windows path.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/178-lib.sh"
for f in "$GATE" "$TRUNK_SH"; do
  first_git="$(code "$f" | grep -E '(^[0-9]+:|[^[:alnum:]_./-])git[[:space:]]' | head -n 1 | cut -d: -f1)"
  [ -n "$first_git" ] || fail "$f runs no git command"
  export_line="$(code "$f" | grep -E '^[0-9]+:[[:space:]]*export[[:space:]](.*[[:space:]])?MSYS_NO_PATHCONV=1([[:space:]]|$)' \
    | grep -F "MSYS2_ARG_CONV_EXCL='*'" | head -n 1 | cut -d: -f1)"
  [ -n "$export_line" ] || fail "$f doesn't export MSYS_NO_PATHCONV=1 and MSYS2_ARG_CONV_EXCL='*'"
  [ "$export_line" -lt "$first_git" ] \
    || fail "$f exports the MSYS settings on line $export_line, after its first git command on line $first_git"
done
exit 0
