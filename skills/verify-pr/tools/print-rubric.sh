#!/usr/bin/env bash
# Print the review rubric, REVIEW.md at the root of a branch on origin, byte for byte. The verifier reads it from
# the PR's base branch, so a PR can't change the rubric that judges it. Fetches the branch first, so a stale clone
# still gets the branch as it is on origin. Works from any folder of a clone or a worktree.
#   print-rubric.sh <base branch>
# Exit status: 0 with the file on standard output, or nothing when the branch has no REVIEW.md. 1 with the reason
# on standard error when the branch can't be read from origin. 2 on a usage error.
set -u
export MSYS_NO_PATHCONV=1 MSYS2_ARG_CONV_EXCL='*'
die() { echo "print-rubric.sh: $1" >&2; exit "${2:-1}"; }

[ "$#" = 1 ] && [ -n "$1" ] || die "usage: print-rubric.sh <base branch>" 2
base="$1"
git check-ref-format --branch "$base" >/dev/null 2>&1 || die "not a branch name: $base" 2
git fetch -q --no-tags origin "+refs/heads/$base:refs/remotes/origin/$base" || die "can't fetch $base from origin"
if [ "$(git cat-file -t "refs/remotes/origin/$base:REVIEW.md" 2>/dev/null)" = blob ]; then
  git cat-file blob "refs/remotes/origin/$base:REVIEW.md" || die "can't read REVIEW.md on $base"
fi
exit 0
