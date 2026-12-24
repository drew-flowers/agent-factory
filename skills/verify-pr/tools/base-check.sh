#!/usr/bin/env bash
# Show that a bug was real: run the tests of a PR's issue on the commit of <base> that the PR started from. Run it
# in a checkout of the PR's head.
# The issue's tests are the test files that the PR adds or changes, as origin's newest lock of the issue holds them.
# Each other file in ACCEPTANCE_DIR that the PR or that lock adds or changes, such as a helper, is taken from the
# lock too. Every other file is the base's. The run uses the check of the checkout that the script runs in, with
# FACTORY_ONLY_TESTS naming those tests, so a check that doesn't read it runs every test. The checkout stays as it
# is.
# Exit 0: the check passed. Exit 1: the check failed. Both print the check's output. Exit 2: no check ran, and
# standard error says why.
#   base-check.sh <base> <N>
set -u

# refuse <reason>: say why no check ran, and exit 2.
refuse() { printf 'base-check.sh: %s\n' "$1" >&2; exit 2; }

# issue_number <text>: print the number without its leading zeros, or nothing if <text> isn't a whole number above 0.
issue_number() {
  local LC_ALL=C
  case "$1" in "" | *[!0123456789]*) return ;; esac
  printf '%s' "${1#"${1%%[!0]*}"}"
}

[ $# -eq 2 ] || refuse "usage: base-check.sh <base> <N>"
base="$1"
n="$(issue_number "$2")"
[ -n "$n" ] || refuse "the issue number must be a whole number above 0, not: '$2'"

root="$(git rev-parse --show-toplevel 2>/dev/null)" || refuse "not in a git checkout"
cd "$root" || refuse "can't enter $root"
[ -f .factory/check.sh ] || refuse "the checkout has no .factory/check.sh"
[ -f .factory/config ] || refuse "the checkout has no .factory/config"
unset ACCEPTANCE_DIR ACCEPTANCE_TESTS
eval "$(sed $'s/\r$//' .factory/config)"
[ -n "${ACCEPTANCE_DIR:-}" ] || refuse ".factory/config sets no ACCEPTANCE_DIR"

heads="$(git ls-remote --heads origin)" || refuse "can't read origin"
{ git check-ref-format "refs/heads/$base" && cut -f2 <<<"$heads" | LC_ALL=C grep -qxF -- "refs/heads/$base"; } \
  || refuse "the base '$base' isn't a branch on origin"
git fetch -q --no-tags origin "+refs/heads/$base:refs/remotes/origin/$base" || refuse "can't read origin's branch $base"

# Only a lock tag on origin counts, so read origin's tags into refs of our own. The fetch replaces what an earlier
# fetch left there.
locks=refs/factory/locks
git fetch -q --no-tags --prune --refmap= origin "+refs/tags/acceptance/*:$locks/acceptance/*" \
  || refuse "can't read origin's lock tags"
lock=""
amendment="$(git for-each-ref --format='%(refname:lstrip=3)' "$locks/acceptance/$n.*" \
  | sed -n "s#^acceptance/$n\.\([0-9][0-9]*\)\$#\1#p" | sort -n | tail -n 1)"
if [ -n "$amendment" ]; then
  lock="acceptance/$n.$amendment"
elif git rev-parse -q --verify "$locks/acceptance/$n" >/dev/null; then
  lock="acceptance/$n"
fi
[ -n "$lock" ] || refuse "issue #$n has no lock on origin"
locked="$(git rev-parse -q --verify "$locks/$lock^{commit}")" || refuse "the lock $lock doesn't lead to a commit"

start="$(git merge-base "refs/remotes/origin/$base" HEAD)" || refuse "the checkout and $base have no commit in common"
lock_start="$(git merge-base "refs/remotes/origin/$base" "$locked")" \
  || refuse "the lock $lock and $base have no commit in common"

# acceptance_files <from> <to>: print each file in ACCEPTANCE_DIR that <to> adds or changes, each one ended by a NUL.
acceptance_files() {
  git diff --no-renames --diff-filter=d --name-only -z "$1" "$2" -- ":(literal)$ACCEPTANCE_DIR"
}

# in_lock <path>: the lock holds the file.
in_lock() { git cat-file -e "$locked:$1" 2>/dev/null; }

files=()
tests=""
while IFS= read -r -d '' f; do
  in_lock "$f" || continue
  files+=(":(literal)$f")
  if [ -n "${ACCEPTANCE_TESTS:-}" ]; then
    s=0; printf '%s\n' "$f" | grep -qE -- "$ACCEPTANCE_TESTS" || s=$?
    [ "$s" != 1 ] || continue
  fi
  tests="$tests$f"$'\n'
done < <(acceptance_files "$start" HEAD)
# With no test to name, the check would run every test, or none.
[ -n "$tests" ] || refuse "the PR adds or changes no test file that $lock holds"
while IFS= read -r -d '' f; do
  ! in_lock "$f" || files+=(":(literal)$f")
done < <(acceptance_files "$lock_start" "$locked")

tmp="$(mktemp -d)" || refuse "can't make a temporary folder"
wt="$tmp/base"
trap 'git worktree remove --force "$wt" >/dev/null 2>&1; rm -rf "$tmp"' EXIT
trap 'exit 2' INT TERM
git worktree add -q --detach "$wt" "$start" || refuse "can't check out $start"
git -C "$wt" checkout -q "$locked" -- "${files[@]}" || refuse "can't check out the tests of $lock"

unset FACTORY_RESULTS FACTORY_CHECK_TESTS FACTORY_CHECK_SHARD
FACTORY_ONLY_TESTS="${tests%$'\n'}" bash "$root/.factory/check.sh" "$wt" && exit 0
exit 1
