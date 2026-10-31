#!/usr/bin/env bash
# Commit the issue's acceptance tests and tag them, which locks them for the rest of the issue.
# Run from the repo, on the issue-<N>-... branch.
set -eu
cd "$(git rev-parse --show-toplevel)"
source <(sed 's/\r$//' .factory/config)
branch="$(git branch --show-current)"
[[ "$branch" =~ ^issue-([0-9]+) ]] || { echo "not on an issue-<N>-... branch: $branch" >&2; exit 1; }
n="${BASH_REMATCH[1]}"; tag="acceptance/$n"
git rev-parse -q --verify "refs/tags/$tag" >/dev/null && { echo "already locked: $tag" >&2; exit 1; }

[ -d "$ACCEPTANCE_DIR" ] || { echo "no tests: $ACCEPTANCE_DIR doesn't exist" >&2; exit 1; }
git add -- "$ACCEPTANCE_DIR"
git diff --cached --quiet -- "$ACCEPTANCE_DIR" && { echo "no new tests in $ACCEPTANCE_DIR" >&2; exit 1; }
git commit -q -m "Add acceptance tests for #$n" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>" -- "$ACCEPTANCE_DIR"
git tag "$tag"
git push -q -u origin "$branch" "refs/tags/$tag"
echo "locked: $tag"
