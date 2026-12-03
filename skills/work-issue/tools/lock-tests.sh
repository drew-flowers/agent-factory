#!/usr/bin/env bash
# Commit the issue's acceptance tests and push a lock branch at that commit, which locks them for the rest of
# the issue. Branches, not tags, because Claude Code cloud sessions can't push tags.
# Run from the repo, on the issue-<N>-... branch.
#   lock-tests.sh                    lock the tests, or relock them after an amendment
#   lock-tests.sh --amend "<reason>" unlock tests that are wrong, so they can be fixed and relocked
set -eu
MAX_AMENDMENTS=2
cd "$(git rev-parse --show-toplevel)"
# eval, not source <(...), which reads nothing on macOS's bash 3.2. $'...' puts a real CR in the pattern,
# because BSD sed reads \r as r.
eval "$(sed $'s/\r$//' .factory/config)"
branch="$(git branch --show-current)"
[[ "$branch" =~ ^issue-([0-9]+)- ]] || { echo "not on an issue-<N>-... branch: $branch" >&2; exit 1; }
n="${BASH_REMATCH[1]}"; lock="acceptance/$n"
# Per checkout, so worktrees don't share it. The hook allows edits to the tests while it exists.
marker="$(git rev-parse --git-path "factory-amend-$n")"

# The issue's locks, one name a line: lock branches on origin, and lock tags from before branches.
# Ask origin, because a fresh clone may not have fetched another session's lock.
remote="$(git ls-remote --heads --tags origin)" || { echo "can't read origin's branches" >&2; exit 1; }
locks="$( { awk '{print $2}' <<<"$remote" | sed -E 's#^refs/(heads|tags)/##; s#\^\{\}$##'; git tag -l; } \
  | grep -E "^acceptance/$n(\.[0-9]+)?$" | sort -u || true)"
locked=""; grep -qxF "$lock" <<<"$locks" && locked=1
amends="$(grep -c "^acceptance/$n\." <<<"$locks" || true)"

# push_lock <name>: push the issue branch, and branch <name> at the same commit, in one push. Then make the
# issue branch track itself: "push -u" with both would make it track the lock, and a later push would move the lock.
# git config, not "branch --set-upstream-to", which fails in a shallow or single-branch clone with no origin/<branch>.
push_lock() {
  git push -q origin "$branch" "HEAD:refs/heads/$1"
  git config "branch.$branch.remote" origin
  git config "branch.$branch.merge" "refs/heads/$branch"
}

# clean_reason: print stdin without any Co-Authored-By: line, so the lock commits don't name a model or anyone
# else. Fail if nothing but white space is left. -a, so a byte that isn't valid UTF-8 doesn't make grep treat
# the reason as binary and print nothing.
clean_reason() {
  local r
  r="$(grep -aviE '^[[:space:]]*Co-Authored-By:' || true)"
  [ -n "$(printf '%s' "$r" | tr -d '[:space:]')" ] \
    || { echo "the reason is empty once its Co-Authored-By: lines are left out: say what's wrong with the tests" >&2; return 1; }
  printf '%s\n' "$r"
}

if [ "${1:-}" = --amend ]; then
  reason="${2:?usage: lock-tests.sh --amend \"<reason the tests are wrong>\"}"
  [ -n "$locked" ] || { echo "not locked yet: just fix the tests" >&2; exit 1; }
  [ ! -e "$marker" ] || { echo "already unlocked: fix the tests, then run lock-tests.sh" >&2; exit 1; }
  [ "$amends" -lt "$MAX_AMENDMENTS" ] || { echo "already amended $amends times: escalate instead (work-issue step 7)" >&2; exit 1; }
  reason="$(printf '%s\n' "$reason" | clean_reason)" || exit 1
  printf '%s\n' "$reason" > "$marker"
  echo "unlocked $ACCEPTANCE_DIR: fix the tests, then run lock-tests.sh to relock"
  exit 0
fi

[ -d "$ACCEPTANCE_DIR" ] || { echo "no tests: $ACCEPTANCE_DIR doesn't exist" >&2; exit 1; }
git add -- "$ACCEPTANCE_DIR"
git diff --cached --quiet -- "$ACCEPTANCE_DIR" && { echo "no changes to the tests in $ACCEPTANCE_DIR" >&2; exit 1; }

if [ -e "$marker" ]; then
  # The reason is in the commit message, where the verifier reads it.
  reason="$(clean_reason < "$marker")" || exit 1
  new="$lock.$((amends + 1))"
  git commit -q -m "Amend acceptance tests for #$n" -m "$reason" -- "$ACCEPTANCE_DIR"
  push_lock "$new"
  rm -f "$marker"
  echo "relocked: $new"
  exit 0
fi

[ -z "$locked" ] || { echo "already locked: $lock. If the tests are wrong, use --amend" >&2; exit 1; }
git commit -q -m "Add acceptance tests for #$n" -- "$ACCEPTANCE_DIR"
push_lock "$lock"
echo "locked: $lock"
