#!/usr/bin/env bash
# Commit the issue's acceptance tests, push the issue branch, and comment "factory-lock: <commit>" on the issue.
# The factory-lock workflow then tags that commit acceptance/<N>, or acceptance/<N>.<k> for an amendment, which
# locks the tests for the rest of the issue. A comment, not a tag push, because Claude Code cloud sessions can't
# push tags. Then wait FACTORY_LOCK_WAIT seconds (180 by default) for the tag: a refusal from the workflow stops
# with exit 1, and no answer only warns, because the gate checks the tag later anyway.
# Run from the repo, on the issue-<N>-... branch.
#   lock-tests.sh                    lock the tests, or relock them after an amendment
#   lock-tests.sh --amend "<reason>" unlock tests that are wrong, so they can be fixed and relocked
set -eu
WAIT="${FACTORY_LOCK_WAIT:-180}"
[[ "$WAIT" =~ ^[0-9]+$ ]] || { echo "FACTORY_LOCK_WAIT must be a whole number of seconds, not: $WAIT" >&2; exit 1; }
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

# The issue's lock tags on origin, one name a line. Ask origin, because a fresh clone may not have fetched
# another session's lock, and a tag made by hand counts too.
remote="$(git ls-remote --tags origin)" || { echo "can't read origin's tags" >&2; exit 1; }
locks="$(awk '{print $2}' <<<"$remote" | sed -E 's#^refs/tags/##; s#\^\{\}$##' \
  | grep -E "^acceptance/$n(\.[0-9]+)?$" | sort -u || true)"
locked=""; grep -qxF "$lock" <<<"$locks" && locked=1
amends="$(grep -c "^acceptance/$n\." <<<"$locks" || true)"

# push_lock <tag> [reason]: push the issue branch, comment "factory-lock: <HEAD>" on the issue, with the reason on
# the lines after it, and wait for the workflow to create <tag>. Exits.
# git config, not "push -u" or "branch --set-upstream-to", which fails in a shallow or single-branch clone.
push_lock() {
  local tag="$1" sha id reply
  sha="$(git rev-parse HEAD)"
  git push -q origin "$branch"
  git config "branch.$branch.remote" origin
  git config "branch.$branch.merge" "refs/heads/$branch"
  id="$(printf 'factory-lock: %s\n%s' "$sha" "${2:+
$2}" | gh api "repos/{owner}/{repo}/issues/$n/comments" -F body=@- --jq .id)" \
    || { echo "pushed $branch, but couldn't comment on issue #$n to lock $sha: run lock-tests.sh again" >&2; exit 1; }
  echo "asked for $tag at $sha, in a comment on issue #$n"
  local end=$((SECONDS + WAIT))
  while :; do
    if [ -n "$(git ls-remote --tags origin "refs/tags/$tag")" ]; then echo "locked: $tag"; exit 0; fi
    # A refusal counts only if it comes after the comment: ids grow.
    reply="$(gh api --paginate "repos/{owner}/{repo}/issues/$n/comments?per_page=100" \
      --jq ".[] | select(.id > $id and (.body | startswith(\"factory-lock refused:\"))) | .body" 2>/dev/null | head -n 20 || true)"
    if [ -n "$reply" ]; then printf '%s\n' "$reply" >&2; exit 1; fi
    [ "$SECONDS" -lt "$end" ] || break
    sleep 3
  done
  echo "warning: no tag $tag on origin after ${WAIT}s. The factory-lock workflow may be slow or not installed:" \
    "check the issue's comments and the repo's Actions. The gate refuses the PR until $tag exists." >&2
  exit 0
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
  git commit -q -m "Amend acceptance tests for #$n" -m "$reason" -- "$ACCEPTANCE_DIR"
  rm -f "$marker"
  push_lock "$lock.$((amends + 1))" "$reason"
fi

[ -z "$locked" ] || { echo "already locked: $lock. If the tests are wrong, use --amend" >&2; exit 1; }
git commit -q -m "Add acceptance tests for #$n" -- "$ACCEPTANCE_DIR"
push_lock "$lock"
