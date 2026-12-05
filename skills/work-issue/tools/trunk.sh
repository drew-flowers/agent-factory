#!/usr/bin/env bash
# Print the trunk: the branch the factory merges work into. It's the branch that BASE_BRANCH names in
# .factory/config on the default branch, or the default branch itself when nothing is set there.
# Reads origin, not the local copy, so a stale clone still gets today's answer. Works from any folder
# of a clone or a worktree.
#   trunk.sh
# Exit status: 0 with the name on standard output, 1 with the reason on standard error.
set -u
# Stop Git Bash rewriting ref:path arguments into Windows paths.
export MSYS_NO_PATHCONV=1 MSYS2_ARG_CONV_EXCL='*'
die() { echo "trunk.sh: $*" >&2; exit 1; }

# The default branch is where origin's HEAD points.
default="$(git ls-remote --symref origin HEAD 2>/dev/null | awk '$1 == "ref:" && $3 == "HEAD" {sub("^refs/heads/", "", $2); print $2}')"
[ -n "$default" ] || die "can't find the default branch: origin's HEAD isn't readable (is there an origin remote?)"

# --no-tags: with remote.origin.tagOpt=--tags, a fetch also fetches every tag, and fails when the clone has a tag
# at another commit than origin's (#125).
git fetch -q --no-tags origin "+refs/heads/$default:refs/remotes/origin/$default" || die "can't fetch $default from origin"
trunk="$default"
if config="$(git show "refs/remotes/origin/$default:.factory/config" 2>/dev/null)"; then
  # Read the setting as the scripts that source the config would, CRLF line endings included.
  # eval, not source <(...), which reads nothing on macOS's bash 3.2. $'...' puts a real CR in the pattern,
  # because BSD sed reads \r as r and drops a final r from each line.
  set="$(set +u; eval "$(printf '%s\n' "$config" | sed $'s/\r$//')" >/dev/null 2>&1; printf '%s' "${BASE_BRANCH-}")"
  [ -z "$set" ] || trunk="$set"
fi

if [ "$trunk" != "$default" ]; then
  git check-ref-format --branch "$trunk" >/dev/null 2>&1 || die "BASE_BRANCH on $default isn't a branch name: $trunk"
  git ls-remote --exit-code --heads origin "refs/heads/$trunk" >/dev/null 2>&1 \
    || die "BASE_BRANCH on $default names $trunk, but origin has no branch $trunk"
fi
echo "$trunk"
