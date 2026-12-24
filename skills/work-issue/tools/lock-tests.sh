#!/usr/bin/env bash
# Commit the issue's acceptance tests, push the issue branch, and comment "factory-lock: <commit>" on the issue.
# The factory-lock workflow then tags that commit acceptance/<N>, or acceptance/<N>.<k> for an amendment, which
# locks the tests for the rest of the issue. A comment, not a tag push, because cloud sessions can't push tags.
# Then wait FACTORY_LOCK_WAIT seconds (180 by default, 999999999 at most) for the tag: a refusal from the workflow
# stops with exit 1, and no answer only warns.
# Before it commits, it runs the check and refuses while anything fails but the new tests. FACTORY_ONLY_TESTS names
# the test files that the lock adds or changes, so a check that reads it runs no other test. Tests that are already in
# a commit get the same check before the first request for that commit's lock, and the refusal says how to undo it.
# A first lock must be one commit on top of the base, so it refuses when the branch already has a commit of its own.
# A first lock only adds tests: it refuses one that changes a file already in ACCEPTANCE_DIR at the base.
# On a rerun, it pushes a lock commit already on the branch only if that commit only adds tests.
# When it, or the workflow, says to start the branch again from the base, it prints the push that replaces the old
# branch on origin, with --force-with-lease. It never makes that push itself.
# With no tag yet, a rerun after code commits asks again for the lock of the branch's first commit, its lock commit.
# Run from the repo, on the issue-<N>-... branch.
#   lock-tests.sh                    lock the tests, or relock them after an amendment
#   lock-tests.sh --amend "<reason>" unlock tests that are wrong, so they can be fixed and relocked
set -eu
WAIT="${FACTORY_LOCK_WAIT:-180}"
[[ "$WAIT" =~ ^[0-9]+$ ]] || { echo "FACTORY_LOCK_WAIT must be a whole number of seconds, not: $WAIT" >&2; exit 1; }
WAIT="${WAIT#"${WAIT%%[!0]*}"}"; [ "${#WAIT}" -le 9 ] || WAIT=999999999; WAIT=$((10#${WAIT:-0}))
MAX_AMENDMENTS=2
tools="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$(git rev-parse --show-toplevel)"
unset ACCEPTANCE_TESTS
eval "$(sed $'s/\r$//' .factory/config)"
branch="$(git branch --show-current)"
[[ "$branch" =~ ^issue-([0-9]+)- ]] || { echo "not on an issue-<N>-... branch: $branch" >&2; exit 1; }
n="${BASH_REMATCH[1]}"; lock="acceptance/$n"
lock_subject="Add acceptance tests for #$n"; amend_subject="Amend acceptance tests for #$n"
marker="$(git rev-parse --git-path "factory-amend-$n")"

# issue_locks: read ref names on stdin, and print each one that is a lock tag of issue $n, without "refs/tags/" and
# without "^{}".
issue_locks() { sed -E 's#^refs/tags/##; s#\^\{\}$##' | grep -E "^acceptance/$n(\.[0-9]+)?$"; }

remote="$(git ls-remote --tags origin)" || { echo "can't read origin's tags" >&2; exit 1; }
locks="$(awk '{print $2}' <<<"$remote" | issue_locks | sort -u || true)"
locked=""; grep -qxF "$lock" <<<"$locks" && locked=1
amends="$(grep -c "^acceptance/$n\." <<<"$locks" || true)"

# push_lock <tag> [reason]: push the issue branch, set it to track itself on origin, comment "factory-lock: <HEAD>"
# on the issue, with the reason on the lines after it, and wait for the workflow to create <tag>. Exits. If an
# earlier run already posted that comment, wait for its tag instead of asking again.
push_lock() {
  git push -q origin "$branch"
  git config "branch.$branch.remote" origin
  git config "branch.$branch.merge" "refs/heads/$branch"
  ask_lock "$(git rev-parse HEAD)" "" "$@"
}

# ask_lock <commit> <again> <tag> [reason]: comment "factory-lock: <commit>" on the issue, with the reason on the
# lines after it, and wait for the workflow to create <tag>, as push_lock does. Exits. With <again> not empty, it
# posts the comment even if an earlier run posted one.
ask_lock() {
  local sha="$1" again="$2" tag="$3" id="" reply
  shift 2
  if [ -z "$again" ]; then find_request "$sha"; id="$request"; fi
  if [ -n "$id" ]; then
    echo "already asked for the lock of $sha on issue #$n: waiting for $tag"
  else
    id="$(printf 'factory-lock: %s\n%s' "$sha" "${2:+
$2}" | gh api "repos/{owner}/{repo}/issues/$n/comments" -F body=@- --jq .id)" \
      || { echo "couldn't comment on issue #$n to lock $sha: run lock-tests.sh again" >&2; exit 1; }
    echo "asked for $tag at $sha, in a comment on issue #$n"
  fi
  rm -f "$marker"
  local end=$((SECONDS + WAIT))
  while :; do
    if [ -n "$(git ls-remote --tags origin "refs/tags/$tag")" ]; then echo "locked: $tag"; exit 0; fi
    reply="$(gh api --paginate "repos/{owner}/{repo}/issues/$n/comments?per_page=100" \
      --jq ".[] | select(.id > $id and (.body | startswith(\"factory-lock refused:\"))) | .body" 2>/dev/null | head -n 20 || true)"
    if [ -n "$reply" ]; then
      printf '%s\n' "$reply" >&2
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

# find_request <commit>: set request to the id of the issue's first "factory-lock: <commit>" comment, or to nothing.
# Exit 1 if the issue's comments can't be read.
find_request() {
  local ids
  ids="$(gh api --paginate "repos/{owner}/{repo}/issues/$n/comments?per_page=100" \
    --jq ".[] | select(.body | split(\"\\n\")[0] | rtrimstr(\"\\r\") == \"factory-lock: $1\") | .id")" \
    || { echo "couldn't read issue #$n's comments to lock $1: run lock-tests.sh again" >&2; exit 1; }
  request="${ids%%$'\n'*}"
}

# clean_reason: print stdin without any Co-Authored-By: line. Fail if nothing but white space is left. A line that
# isn't valid UTF-8 is still text.
clean_reason() {
  local r
  r="$(grep -aviE '^[[:space:]]*Co-Authored-By:' || true)"
  [ -n "$(printf '%s' "$r" | tr -d '[:space:]')" ] \
    || { echo "the reason is empty once its Co-Authored-By: lines are left out: say what's wrong with the tests" >&2; return 1; }
  printf '%s\n' "$r"
}

# is_new <path> <new test>...: <path> is one of the new tests.
is_new() {
  local p="$1" f; shift
  for f in "$@"; do [ "$f" != "$p" ] || return 0; done
  return 1
}

# find_lock_tests <git diff arguments>...: set lock_tests to the test files that the diff adds or changes and that
# exist, one a line. A test file is a file in ACCEPTANCE_DIR that ACCEPTANCE_TESTS matches, as the gate matches it,
# or each file there when ACCEPTANCE_TESTS is unset.
find_lock_tests() {
  local f s
  lock_tests=""
  while IFS= read -r -d '' f; do
    [ -e "$f" ] || continue
    if [ -n "${ACCEPTANCE_TESTS:-}" ]; then
      s=0; printf '%s\n' "$f" | grep -qE -- "$ACCEPTANCE_TESTS" || s=$?
      [ "$s" != 1 ] || continue
    fi
    lock_tests="$lock_tests$f"$'\n'
  done < <(git diff --no-renames --diff-filter=d --name-only -z "$@" -- "$ACCEPTANCE_DIR")
}

# check_tests <undo> <git diff arguments>...: run the checkout's .factory/check.sh with FACTORY_RESULTS before a
# request for a lock. The new tests are the files in ACCEPTANCE_DIR that the diff names. Refuse, with nothing
# committed, posted or pushed, if the check reports no results, or a fail line for anything but the new tests:
# another test, or a step such as shellcheck. New tests may fail. A refusal ends with what <undo> prints.
# FACTORY_ONLY_TESTS holds the test files of the lock, and is unset when there are none, so the check then runs
# every test. The caller's FACTORY_ONLY_TESTS, FACTORY_CHECK_SHARD and FACTORY_CHECK_TESTS don't reach the check,
# so none of them drops a test of the lock.
check_tests() {
  local undo="$1" new=() f rdir results line bad=""
  shift
  while IFS= read -r -d '' f; do new+=("$f"); done < <(git diff --name-only -z "$@" -- "$ACCEPTANCE_DIR")
  rdir="$(mktemp -d)"; results="$rdir/results"
  echo "running the check before locking: .factory/check.sh"
  find_lock_tests "$@"
  (
    unset FACTORY_CHECK_TESTS FACTORY_CHECK_SHARD FACTORY_ONLY_TESTS
    [ -z "$lock_tests" ] || export FACTORY_ONLY_TESTS="${lock_tests%$'\n'}"
    FACTORY_RESULTS="$results" bash .factory/check.sh .
  ) > "$rdir/output" 2>&1 || true
  if [ ! -f "$results" ] || ! LC_ALL=C grep -aq '[^[:space:]]' "$results"; then
    git reset -q -- "$ACCEPTANCE_DIR"
    echo "the check reported no test results, so lock-tests.sh can't tell what fails. Its output: $rdir/output" >&2
    "$undo"
    exit 1
  fi
  while IFS= read -r line || [ -n "$line" ]; do
    case "$line" in "fail "*) is_new "${line#fail }" ${new[@]+"${new[@]}"} || bad="$bad$line"$'\n' ;; esac
  done < <(LC_ALL=C tr -d '\r' < "$results")
  if [ -n "$bad" ]; then
    git reset -q -- "$ACCEPTANCE_DIR"
    echo "the check fails on more than the new tests, so locking them now would lock a test that may be wrong." >&2
    printf '%s' "$bad" >&2
    echo "Fix these, then run lock-tests.sh again. The check's output: $rdir/output" >&2
    "$undo"
    exit 1
  fi
}

# check_commit <commit> <undo>: check_tests for the tests that <commit> adds or changes, unless the issue already
# has the request for the lock of <commit>.
check_commit() {
  find_request "$1"
  [ -n "$request" ] || check_tests "$2" "$1^" "$1"
}

# origin_holds <commit>: origin's copy of the issue branch holds <commit>.
origin_holds() {
  git fetch -q origin "+refs/heads/$branch:refs/remotes/origin/$branch" 2>/dev/null \
    && git merge-base --is-ancestor "$1" "refs/remotes/origin/$branch"
}

# undo_nothing: print nothing, for tests that aren't in a commit yet.
undo_nothing() { :; }

# undo_head: print, to stderr, how to undo HEAD, a commit of tests.
undo_head() {
  echo "The tests are in a commit. Undo it, which keeps its changes:" >&2
  echo "  git reset --soft HEAD^" >&2
  if origin_holds HEAD; then
    echo "Origin's branch holds that commit, so replace it there too:" >&2
    force_push_line
  fi
}

# undo_branch: print, to stderr, how to undo a first lock's commit that has code after it.
undo_branch() {
  restart_branch "The tests are in a commit with code after it. "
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
# again from the base.
restart_push() {
  echo "Then replace the old branch on origin before you run lock-tests.sh again:" >&2
  force_push_line
}

# force_push_line: print, to stderr, the command that replaces the branch on origin.
force_push_line() { echo "  git push --force-with-lease origin $branch" >&2; }

# restart_branch <reason> [<from>]: print, to stderr, the reason, the instruction to start the branch again from
# <from>, $base by default, and the push that replaces the old branch on origin. The instruction follows the reason
# with nothing between them, so the reason ends with the space or the newline that parts them.
restart_branch() {
  printf '%sStart the branch again from %s: keep the tests, lock them, and only then commit code.\n' \
    "$1" "${2:-$base}" >&2
  restart_push
}

# first_on_base <commit>: the tests come before the code, so a first lock's commit is one commit on top
# of the base, and the lock workflow refuses any other. <commit> is where the lock's commit goes. Exit 1, with
# nothing committed, pushed or posted, if it has a commit that the base lacks. The base is the branch that the
# issue's PR targets: milestone-<M>, or the trunk.
first_on_base() {
  fetch_base
  [ "$(git rev-list --count "$1" --not "refs/remotes/origin/$base")" != 0 ] || return 0
  git reset -q -- "$ACCEPTANCE_DIR"
  restart_branch "$branch has a commit that $base lacks, so its tests wouldn't come before the code."$'\n'
  exit 1
}

# find_changed_earlier_tests <git diff arguments>...: set changed_earlier_tests to the files in ACCEPTANCE_DIR that the
# diff modifies, deletes, renames, or changes the mode or the type of: each change but an added file. One a line,
# indented. A renamed file counts by its old name.
find_changed_earlier_tests() {
  local f
  changed_earlier_tests=""
  while IFS= read -r -d '' f; do changed_earlier_tests="$changed_earlier_tests  $f"$'\n'; done \
    < <(git diff --no-renames --diff-filter=a --name-only -z "$@" -- ":(literal)$ACCEPTANCE_DIR")
}

# refuse_changed_earlier_tests <first line> [<next step>]: print, to stderr, the first line, the files in
# $changed_earlier_tests, and that a first lock keeps each of them, with the next step after it on the same line.
refuse_changed_earlier_tests() {
  echo "$1" >&2
  printf '%s' "$changed_earlier_tests" >&2
  echo "Keep each of them as it is at $base: a first lock only adds tests.${2:-}" >&2
}

# only_tests <commit>: a first lock's commit only adds files in ACCEPTANCE_DIR. Exit 1, with nothing pushed or
# posted, naming each file outside ACCEPTANCE_DIR that <commit> changes, and each file in ACCEPTANCE_DIR that it
# changes but doesn't add. A file moved into ACCEPTANCE_DIR counts by its old name.
only_tests() {
  local f files=() s=0 sha
  sha="$(git rev-parse "$1")"
  git diff --quiet --no-renames "$sha^" "$sha" -- . ":(exclude,literal)$ACCEPTANCE_DIR" || s=$?
  [ "$s" = 0 ] || [ "$s" = 1 ] || { echo "can't read the files that $sha changes" >&2; exit 1; }
  find_changed_earlier_tests "$sha^" "$sha"
  [ "$s" = 1 ] || [ -n "$changed_earlier_tests" ] || return 0
  if [ "$s" = 1 ]; then
    while IFS= read -r -d '' f; do files+=("$f"); done \
      < <(git diff --no-renames --name-only -z "$sha^" "$sha" -- . ":(exclude,literal)$ACCEPTANCE_DIR")
    echo "$sha, the commit \"$lock_subject\", changes files outside $ACCEPTANCE_DIR:" >&2
    printf '  %s\n' "${files[@]}" >&2
  fi
  if [ -n "$changed_earlier_tests" ]; then
    refuse_changed_earlier_tests \
      "$sha, the commit \"$lock_subject\", changes files that are in $ACCEPTANCE_DIR at $base:"
  fi
  restart_branch "A first lock may change only the tests, and only add them. " "its base"
  exit 1
}

# relock_after_code: an earlier run warned that no tag came, and code was committed since. If the branch's first
# commit after the base is its lock commit, "Add acceptance tests for #<N>", ask for that lock again, with a new
# comment even if an earlier run posted one, and exit. Push only if origin's copy of the branch lacks the lock
# commit. Exit 1, with nothing pushed or posted, if the lock commit changes a file outside ACCEPTANCE_DIR. Return
# if the branch has no lock commit.
relock_after_code() {
  local first
  fetch_base
  first="$(git rev-list --reverse HEAD --not "refs/remotes/origin/$base" | head -n 1)"
  [ -n "$first" ] && [ "$(git log -1 --format=%s "$first")" = "$lock_subject" ] || return 0
  only_tests "$first"
  check_commit "$first" undo_branch
  origin_holds "$first" || git push -q origin "$branch"
  echo "no tag $lock on origin, and $branch has commits after its lock commit: asking again for the lock of $first"
  ask_lock "$first" again "$lock"
}

if [ "${1:-}" = --amend ]; then
  reason="${2:?usage: lock-tests.sh --amend \"<reason the tests are wrong>\"}"
  [ -n "$locked" ] || { echo "not locked yet: just fix the tests" >&2; exit 1; }
  [ ! -e "$marker" ] || { echo "already unlocked: fix the tests, then run lock-tests.sh" >&2; exit 1; }
  [ "$amends" -lt "$MAX_AMENDMENTS" ] || { echo "already amended $amends times: go to step 7 of work-issue, which says when to escalate" >&2; exit 1; }
  reason="$(printf '%s\n' "$reason" | clean_reason)" || exit 1
  printf '%s\n' "$reason" > "$marker"
  echo "unlocked $ACCEPTANCE_DIR: fix the tests, then run lock-tests.sh to relock"
  exit 0
fi

[ -d "$ACCEPTANCE_DIR" ] || { echo "no tests: $ACCEPTANCE_DIR doesn't exist" >&2; exit 1; }
git add -- "$ACCEPTANCE_DIR"
if git diff --cached --quiet -- "$ACCEPTANCE_DIR"; then
  subject="$(git log -1 --format=%s)"
  head_tagged=""
  awk -v h="$(git rev-parse HEAD)" '$1 == h {print $2}' <<<"$remote" | issue_locks | grep -q . && head_tagged=1
  if [ -z "$head_tagged" ] && [ "$subject" = "$amend_subject" ] && [ -n "$locked" ]; then
    check_commit "$(git rev-parse HEAD)" undo_head
    push_lock "$lock.$((amends + 1))" "$(git log -1 --format=%b)"
  elif [ -z "$head_tagged" ] && [ "$subject" = "$lock_subject" ] && [ -z "$locked" ]; then
    first_on_base HEAD^
    only_tests HEAD
    check_commit "$(git rev-parse HEAD)" undo_head
    push_lock "$lock"
  fi
  [ -n "$locked" ] || relock_after_code
  echo "no changes to the tests in $ACCEPTANCE_DIR" >&2
  [ -n "$locked" ] || first_on_base HEAD
  exit 1
fi

if [ -e "$marker" ]; then
  reason="$(clean_reason < "$marker")" || exit 1
  check_tests undo_nothing --cached
  git commit -q -m "$amend_subject" -m "$reason" -- "$ACCEPTANCE_DIR"
  push_lock "$lock.$((amends + 1))" "$reason"
fi

[ -z "$locked" ] || { echo "already locked: $lock. If the tests are wrong, use --amend" >&2; exit 1; }
first_on_base HEAD
find_changed_earlier_tests --cached HEAD
if [ -n "$changed_earlier_tests" ]; then
  git reset -q -- "$ACCEPTANCE_DIR"
  refuse_changed_earlier_tests "the tests to lock change files that are in $ACCEPTANCE_DIR at $base:" \
    " Then run lock-tests.sh again."
  exit 1
fi
check_tests undo_nothing --cached
git commit -q -m "$lock_subject" -- "$ACCEPTANCE_DIR"
push_lock "$lock"
