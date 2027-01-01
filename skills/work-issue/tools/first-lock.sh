# shellcheck shell=bash
# The judgement of a first lock, and how to undo a commit of tests or start the branch again. lock-tests.sh sources it,
# and sets tools, n, branch, lock_subject and ACCEPTANCE_DIR. issue_base comes from issue-base.sh, and
# outside_acceptance from acceptance-tests.sh. Runs on macOS's bash 3.2.
: "${tools-}" "${n-}" "${branch-}" "${lock_subject-}" "${ACCEPTANCE_DIR-}"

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
  base="$(issue_base "$n" "")" || { echo "can't read issue #$n to find its base branch" >&2; exit 1; }
  [ -n "$base" ] || base="$(bash "$tools/trunk.sh")" || exit 1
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
  outside_acceptance "$sha" --quiet || s=$?
  [ "$s" = 0 ] || [ "$s" = 1 ] || { echo "can't read the files that $sha changes" >&2; exit 1; }
  find_changed_earlier_tests "$sha^" "$sha"
  [ "$s" = 1 ] || [ -n "$changed_earlier_tests" ] || return 0
  if [ "$s" = 1 ]; then
    while IFS= read -r -d '' f; do files+=("$f"); done \
      < <(outside_acceptance "$sha" --name-only -z)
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
