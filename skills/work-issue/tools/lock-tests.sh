#!/usr/bin/env bash
# Commit the issue's acceptance tests and tag them, which locks them for the rest of the issue.
# Run from the repo, on the issue-<N>-... branch.
#   lock-tests.sh                    lock the tests, or relock them after an amendment
#   lock-tests.sh --amend "<reason>" unlock tests that are wrong, so they can be fixed and relocked
set -eu
MAX_AMENDMENTS=2
cd "$(git rev-parse --show-toplevel)"
source <(sed 's/\r$//' .factory/config)
branch="$(git branch --show-current)"
[[ "$branch" =~ ^issue-([0-9]+) ]] || { echo "not on an issue-<N>-... branch: $branch" >&2; exit 1; }
n="${BASH_REMATCH[1]}"; tag="acceptance/$n"
# Per checkout, so worktrees don't share it. The hook allows edits to the tests while it exists.
marker="$(git rev-parse --git-path "factory-amend-$n")"
amends="$(git tag -l "$tag.*" | wc -l)"
trailer="Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"

if [ "${1:-}" = --amend ]; then
  reason="${2:?usage: lock-tests.sh --amend \"<reason the tests are wrong>\"}"
  git rev-parse -q --verify "refs/tags/$tag" >/dev/null || { echo "not locked yet: just fix the tests" >&2; exit 1; }
  [ ! -e "$marker" ] || { echo "already unlocked: fix the tests, then run lock-tests.sh" >&2; exit 1; }
  [ "$amends" -lt "$MAX_AMENDMENTS" ] || { echo "already amended $amends times: escalate instead (work-issue step 7)" >&2; exit 1; }
  printf '%s\n' "$reason" > "$marker"
  echo "unlocked $ACCEPTANCE_DIR: fix the tests, then run lock-tests.sh to relock"
  exit 0
fi

[ -d "$ACCEPTANCE_DIR" ] || { echo "no tests: $ACCEPTANCE_DIR doesn't exist" >&2; exit 1; }
git add -- "$ACCEPTANCE_DIR"
git diff --cached --quiet -- "$ACCEPTANCE_DIR" && { echo "no changes to the tests in $ACCEPTANCE_DIR" >&2; exit 1; }

if [ -e "$marker" ]; then
  reason="$(cat "$marker")"; new="$tag.$((amends + 1))"
  git commit -q -m "Amend acceptance tests for #$n" -m "$reason" -m "$trailer" -- "$ACCEPTANCE_DIR"
  # Annotated, so the reason travels with the tag for the verifier.
  git tag -a "$new" -m "$reason"
  git push -q -u origin "$branch" "refs/tags/$new"
  rm -f "$marker"
  echo "relocked: $new"
  exit 0
fi

git rev-parse -q --verify "refs/tags/$tag" >/dev/null && { echo "already locked: $tag. If the tests are wrong, use --amend" >&2; exit 1; }
git commit -q -m "Add acceptance tests for #$n" -m "$trailer" -- "$ACCEPTANCE_DIR"
git tag "$tag"
git push -q -u origin "$branch" "refs/tags/$tag"
echo "locked: $tag"
