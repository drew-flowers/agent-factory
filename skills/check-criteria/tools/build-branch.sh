#!/usr/bin/env bash
# Print the build branch: the branch on origin that a changeset's issues will build on.
#   build-branch.sh             the trunk, as trunk.sh prints it
#   build-branch.sh <M>         milestone-<M> when origin has it, else the trunk. <M> is a whole number: digits 0 to 9
#                               alone. Its leading zeros don't count, so 007 is milestone 7.
#   build-branch.sh <branch>    <branch>, when origin has a branch with exactly that name
# Reads origin, not the local copy. Works from any folder of a clone or a worktree.
# Exit status: 0 with the name on standard output. 1 with the reason on standard error, when origin has no such
# branch or trunk.sh fails. 2 with git's error on standard error, when git ls-remote can't reach origin.
set -u
export MSYS_NO_PATHCONV=1 MSYS2_ARG_CONV_EXCL='*'
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Origin's branches, one full ref name a line. One listing answers every question that this script asks of origin.
if ! heads="$(git ls-remote --heads origin)"; then
  echo "build-branch.sh: git ls-remote can't reach origin" >&2
  exit 2
fi

# on_origin <name>: whether origin has a branch with exactly this name.
on_origin() {
  printf '%s\n' "$heads" | NAME="refs/heads/$1" awk -F '\t' '$2 == ENVIRON["NAME"] { found = 1 } END { exit !found }'
}

# trunk: print the trunk, or pass on trunk.sh's error and exit 1.
trunk() {
  local name
  name="$(bash "$here/../../work-issue/tools/trunk.sh")" || exit 1
  printf '%s\n' "$name"
}

if [ "$#" = 0 ]; then
  trunk
  exit 0
fi

arg="$1"
case "$arg" in
  "" | *[!0123456789]*)
    if on_origin "$arg"; then printf '%s\n' "$arg"; exit 0; fi
    printf 'build-branch.sh: origin has no branch %s\n' "$arg" >&2
    exit 1 ;;
esac

m="${arg#"${arg%%[!0]*}"}"
milestone="milestone-${m:-0}"
if on_origin "$milestone"; then printf '%s\n' "$milestone"; else trunk; fi
