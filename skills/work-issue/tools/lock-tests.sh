#!/usr/bin/env bash
# Commit the issue's acceptance tests, push the issue branch, and comment "factory-lock: <commit>" on the issue.
# The factory-lock workflow then tags that commit acceptance/<N>, or acceptance/<N>.<k> for an amendment, which
# locks the tests for the rest of the issue. A comment, not a tag push, because Claude Code cloud sessions can't
# push tags. Then wait FACTORY_LOCK_WAIT seconds (180 by default, 999999999 at most) for the tag: a refusal from the
# workflow stops with exit 1, and no answer only warns, because the gate checks the tag later anyway.
# Before it commits, it runs the check and refuses while anything fails but the new tests.
# A first lock must be one commit on top of the base, so it refuses when the branch already has a commit of its own.
# On a rerun, it pushes a lock commit already on the branch only if that commit changes only the tests.
# When it, or the workflow, says to start the branch again from the base, it prints the push that replaces the old
# branch on origin, with --force-with-lease. It never makes that push itself.
# With no tag yet, a rerun after code commits asks again for the lock of the branch's first commit, its lock commit.
# Run from the repo, on the issue-<N>-... branch.
#   lock-tests.sh                    lock the tests, or relock them after an amendment
#   lock-tests.sh --amend "<reason>" unlock tests that are wrong, so they can be fixed and relocked
set -eu
WAIT="${FACTORY_LOCK_WAIT:-180}"
[[ "$WAIT" =~ ^[0-9]+$ ]] || { echo "FACTORY_LOCK_WAIT must be a whole number of seconds, not: $WAIT" >&2; exit 1; }
# More than 9 digits after any leading zeros would overflow, and could wrap to a wait that gives up at once, so they
# mean 999999999. 10#, so a leading zero doesn't make it octal.
WAIT="${WAIT#"${WAIT%%[!0]*}"}"; [ "${#WAIT}" -le 9 ] || WAIT=999999999; WAIT=$((10#${WAIT:-0}))
MAX_AMENDMENTS=2
tools="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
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
# the lines after it, and wait for the workflow to create <tag>. Exits. If an earlier run already posted that
# comment, wait for its tag instead of asking again, so a second comment can't make a second tag.
# git config, not "push -u" or "branch --set-upstream-to", which fails in a shallow or single-branch clone.
push_lock() {
  git push -q origin "$branch"
  git config "branch.$branch.remote" origin
  git config "branch.$branch.merge" "refs/heads/$branch"
  ask_lock "$(git rev-parse HEAD)" "" "$@"
}

# ask_lock <commit> <again> <tag> [reason]: comment "factory-lock: <commit>" on the issue, with the reason on the
# lines after it, and wait for the workflow to create <tag>, as push_lock does. Exits. With <again> not empty, it
# posts the comment even if an earlier run posted one, because that one got no answer.
ask_lock() {
  local sha="$1" again="$2" tag="$3" id="" reply
  shift 2
  [ -n "$again" ] || id="$(gh api --paginate "repos/{owner}/{repo}/issues/$n/comments?per_page=100" \
    --jq ".[] | select(.body | split(\"\\n\")[0] | rtrimstr(\"\\r\") == \"factory-lock: $sha\") | .id" | head -n 1)" \
    || { echo "couldn't read issue #$n's comments to lock $sha: run lock-tests.sh again" >&2; exit 1; }
  if [ -n "$id" ]; then
    echo "already asked for the lock of $sha on issue #$n: waiting for $tag"
  else
    id="$(printf 'factory-lock: %s\n%s' "$sha" "${2:+
$2}" | gh api "repos/{owner}/{repo}/issues/$n/comments" -F body=@- --jq .id)" \
      || { echo "couldn't comment on issue #$n to lock $sha: run lock-tests.sh again" >&2; exit 1; }
    echo "asked for $tag at $sha, in a comment on issue #$n"
  fi
  # The comment is posted, so the amendment is done: the hook blocks edits to the tests again.
  rm -f "$marker"
  local end=$((SECONDS + WAIT))
  while :; do
    if [ -n "$(git ls-remote --tags origin "refs/tags/$tag")" ]; then echo "locked: $tag"; exit 0; fi
    # A refusal counts only if it comes after the comment: ids grow.
    reply="$(gh api --paginate "repos/{owner}/{repo}/issues/$n/comments?per_page=100" \
      --jq ".[] | select(.id > $id and (.body | startswith(\"factory-lock refused:\"))) | .body" 2>/dev/null | head -n 20 || true)"
    if [ -n "$reply" ]; then
      printf '%s\n' "$reply" >&2
      # A refusal that says to start the branch again is the builder's to fix. Any other is an escalation.
      if tr -d '\r' <<<"$reply" | LC_ALL=C grep -aqi 'start the branch again'; then restart_push; fi
      exit 1
    fi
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

# check_first: run the checkout's .factory/check.sh with FACTORY_RESULTS before the tests are committed. Refuse,
# with nothing committed, posted or pushed, if it reports no results, or a fail line for anything but the new tests
# staged in ACCEPTANCE_DIR: another test, or a step such as shellcheck. New tests may fail: their work isn't done.
# is_new <path> <new test>...: <path> is one of the new tests.
is_new() {
  local p="$1" f; shift
  for f in "$@"; do [ "$f" != "$p" ] || return 0; done
  return 1
}
check_first() {
  local new=() f rdir results line bad=""
  # -z, because git quotes a name with a quote, backslash, tab or newline in it, even with core.quotePath off.
  while IFS= read -r -d '' f; do new+=("$f"); done < <(git diff --cached --name-only -z -- "$ACCEPTANCE_DIR")
  rdir="$(mktemp -d)"; results="$rdir/results"
  echo "running the check before locking: .factory/check.sh"
  FACTORY_RESULTS="$results" bash .factory/check.sh . > "$rdir/output" 2>&1 || true
  if [ ! -f "$results" ] || ! LC_ALL=C grep -aq '[^[:space:]]' "$results"; then
    git reset -q -- "$ACCEPTANCE_DIR"
    echo "the check reported no test results, so lock-tests.sh can't tell what fails. Its output: $rdir/output" >&2
    exit 1
  fi
  # || [ -n "$line" ]: read fails on a last line with no newline, but that line counts too.
  while IFS= read -r line || [ -n "$line" ]; do
    case "$line" in "fail "*) is_new "${line#fail }" ${new[@]+"${new[@]}"} || bad="$bad$line"$'\n' ;; esac
  done < <(LC_ALL=C tr -d '\r' < "$results")
  if [ -n "$bad" ]; then
    git reset -q -- "$ACCEPTANCE_DIR"
    echo "the check fails on more than the new tests, so locking them now would lock a test that may be wrong." >&2
    printf '%s' "$bad" >&2
    echo "Fix these, then run lock-tests.sh again. The check's output: $rdir/output" >&2
    exit 1
  fi
}

# fetch_base: set base to the branch that the issue's PR targets, milestone-<M> or the trunk, and fetch it.
fetch_base() {
  local m
  m="$(gh api "repos/{owner}/{repo}/issues/$n" --jq '.milestone.number // empty')" \
    || { echo "can't read issue #$n to find its base branch" >&2; exit 1; }
  if [ -n "$m" ]; then base="milestone-$m"; else base="$(bash "$tools/trunk.sh")" || exit 1; fi
  git fetch -q origin "+refs/heads/$base:refs/remotes/origin/$base" \
    || { echo "can't fetch $base, the base branch of issue #$n" >&2; exit 1; }
}

# restart_push: print, to stderr, the push that replaces the old branch on origin once the builder has started it
# again from the base, because a plain push is refused on origin when the old branch is there.
restart_push() {
  echo "Then replace the old branch on origin before you run lock-tests.sh again:" >&2
  echo "  git push --force-with-lease origin $branch" >&2
}

# first_on_base <commit>: the tests come before the code (ADR 0018), so a first lock's commit is one commit on top
# of the base, and the lock workflow refuses any other. <commit> is where the lock's commit goes. Exit 1, with
# nothing committed, pushed or posted, if it has a commit that the base lacks. The base is the branch that the
# issue's PR targets: milestone-<M>, or the trunk.
first_on_base() {
  fetch_base
  [ "$(git rev-list --count "$1" --not "refs/remotes/origin/$base")" != 0 ] || return 0
  git reset -q -- "$ACCEPTANCE_DIR"
  echo "$branch has a commit that $base lacks, so its tests wouldn't come before the code." >&2
  echo "Start the branch again from $base: keep the tests, lock them, and only then commit code." >&2
  restart_push
  exit 1
}

# only_tests <commit>: a first lock's commit changes only files in ACCEPTANCE_DIR, and the lock workflow refuses
# any other. On a rerun, <commit> may be one made by hand, so check it before it's pushed. Exit 1, with nothing
# pushed or posted, naming each file outside ACCEPTANCE_DIR that it changes. --no-renames, so a file moved into
# ACCEPTANCE_DIR counts by its old name. -z, so a name with a quote or other odd character comes out as it is.
only_tests() {
  local f files=() s=0 sha
  sha="$(git rev-parse "$1")"
  git diff --quiet --no-renames "$sha^" "$sha" -- . ":(exclude,literal)$ACCEPTANCE_DIR" || s=$?
  [ "$s" != 0 ] || return 0
  [ "$s" = 1 ] || { echo "can't read the files that $sha changes" >&2; exit 1; }
  while IFS= read -r -d '' f; do files+=("$f"); done \
    < <(git diff --no-renames --name-only -z "$sha^" "$sha" -- . ":(exclude,literal)$ACCEPTANCE_DIR")
  echo "$sha, the commit \"Add acceptance tests for #$n\", changes files outside $ACCEPTANCE_DIR:" >&2
  printf '  %s\n' "${files[@]}" >&2
  echo "A first lock may change only the tests. Start the branch again from its base: keep the tests, lock them," \
    "and only then commit code." >&2
  restart_push
  exit 1
}

# relock_after_code: an earlier run warned that no tag came, and code was committed since. If the branch's first
# commit after the base is its lock commit, "Add acceptance tests for #<N>", ask for that lock again, with a new
# comment even if an earlier run posted one, and exit. Push only if origin's copy of the branch lacks the lock
# commit, which the workflow needs. Exit 1, with nothing pushed or posted, if the lock commit changes a file
# outside ACCEPTANCE_DIR. Return if the branch has no lock commit.
relock_after_code() {
  local first
  fetch_base
  first="$(git rev-list --reverse HEAD --not "refs/remotes/origin/$base" | head -n 1)"
  [ -n "$first" ] && [ "$(git log -1 --format=%s "$first")" = "Add acceptance tests for #$n" ] || return 0
  only_tests "$first"
  if ! git fetch -q origin "+refs/heads/$branch:refs/remotes/origin/$branch" 2>/dev/null \
     || ! git merge-base --is-ancestor "$first" "refs/remotes/origin/$branch"; then
    git push -q origin "$branch"
  fi
  echo "no tag $lock on origin, and $branch has commits after its lock commit: asking again for the lock of $first"
  ask_lock "$first" again "$lock"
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
if git diff --cached --quiet -- "$ACCEPTANCE_DIR"; then
  # A rerun after a run that committed the tests but couldn't comment, or didn't see the tag: if HEAD is this
  # script's lock commit and no lock tag of the issue points at it, carry on with it.
  subject="$(git log -1 --format=%s)"
  head_tagged=""
  awk -v h="$(git rev-parse HEAD)" '$1 == h {print $2}' <<<"$remote" | sed -E 's#^refs/tags/##; s#\^\{\}$##' \
    | grep -qE "^acceptance/$n(\.[0-9]+)?$" && head_tagged=1
  if [ -z "$head_tagged" ] && [ "$subject" = "Amend acceptance tests for #$n" ] && [ -n "$locked" ]; then
    push_lock "$lock.$((amends + 1))" "$(git log -1 --format=%b)"
  elif [ -z "$head_tagged" ] && [ "$subject" = "Add acceptance tests for #$n" ] && [ -z "$locked" ]; then
    first_on_base HEAD^
    only_tests HEAD
    push_lock "$lock"
  fi
  [ -n "$locked" ] || relock_after_code
  echo "no changes to the tests in $ACCEPTANCE_DIR" >&2
  [ -n "$locked" ] || first_on_base HEAD
  exit 1
fi

if [ -e "$marker" ]; then
  # The reason is in the commit message, where the verifier reads it.
  reason="$(clean_reason < "$marker")" || exit 1
  check_first
  git commit -q -m "Amend acceptance tests for #$n" -m "$reason" -- "$ACCEPTANCE_DIR"
  push_lock "$lock.$((amends + 1))" "$reason"
fi

[ -z "$locked" ] || { echo "already locked: $lock. If the tests are wrong, use --amend" >&2; exit 1; }
first_on_base HEAD
check_first
git commit -q -m "Add acceptance tests for #$n" -- "$ACCEPTANCE_DIR"
push_lock "$lock"
