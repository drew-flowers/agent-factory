#!/usr/bin/env bash
# #144: Given a hand-made lock commit, when `lock-tests.sh <N>` runs, then it exits with a status other than 0, and
# its output names each file outside ACCEPTANCE_DIR. Origin's copy of the branch doesn't change, and no
# `factory-lock:` comment appears on issue N. Given a commit like a hand-made lock commit that changes only files in
# ACCEPTANCE_DIR, when `lock-tests.sh <N>` runs, then it pushes the branch and posts `factory-lock: <commit>` on
# issue N.
# The hand-made cases are in 144-lib.sh: code with the tests, code alone, several files with awkward names, a
# deleted file, a file moved into ACCEPTANCE_DIR, a changed mode, a folder or file whose name starts as
# ACCEPTANCE_DIR's does, an ACCEPTANCE_DIR set to another folder, a milestone base, a branch already on origin, and
# a branch whose copy on origin is an earlier commit than the clone's, which stays so. In the others, origin has
# the branch at the lock commit or not at all, and that stays so too. Each case runs lock-tests.sh once, and checks
# both what it prints and what it leaves on origin and the issue.
# The tests-only commit adds issue 5's test, and in some cases also: a test in a folder under ACCEPTANCE_DIR, a
# test whose name has a space, the deletion of an earlier test, or a changed mode of an earlier test. Or
# ACCEPTANCE_DIR is another folder, the issue has a milestone, or the branch is on origin already.
# Each case starts from one of three saved fixtures that setup_case in 144-lib.sh makes: "plain", "other-dir" and
# "milestone", with the clone on the issue branch.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/123-lib.sh"
source "$(dirname "$0")/144-lib.sh"

# start <case>: restore the fixture of the case, and set BASE and BRANCH as setup_case does.
# shellcheck disable=SC2034
start() {
  case "$1" in
    other-dir | milestone) fx_restore "$1" ;;
    *) fx_restore plain ;;
  esac
  BRANCH=issue-5-change
  if [ "$1" = milestone ]; then BASE=milestone-2; else BASE=main; fi
}

# hand_made <case>: lock-tests.sh refuses the case's hand-made lock commit, and changes nothing.
hand_made() {
  start "$1"
  hand_change "$1"
  before="$(git -C "$ORIGIN" rev-parse -q --verify "refs/heads/$BRANCH" || true)"
  fx_lock 5
  [ "$STATUS" != 0 ] || fail "lock-tests.sh exited 0"
  while IFS= read -r f; do
    grep -qF -- "$f" "$OUT" || fail "the output doesn't name $f"
  done <<<"$OUTSIDE"
  after="$(git -C "$ORIGIN" rev-parse -q --verify "refs/heads/$BRANCH" || true)"
  [ "$after" = "$before" ] || fail "origin's $BRANCH moved from '$before' to '$after'"
  [ -z "$(lock_comments)" ] || fail "a factory-lock: comment appeared: $(lock_comments)"
}

# tests_only <case>: lock-tests.sh pushes the case's tests-only lock commit and asks for its lock.
tests_only() {
  start "$1"
  dir="$(dir_of_case "$1")"
  mkdir -p "$WORK/$dir"
  printf '#!/usr/bin/env bash\nexit 0\n' > "$WORK/$dir/5.test.sh"
  case "$1" in
    nested) mkdir -p "$WORK/$dir/deep"; printf '#!/usr/bin/env bash\nexit 0\n' > "$WORK/$dir/deep/5.test.sh" ;;
    spaced) printf '#!/usr/bin/env bash\nexit 0\n' > "$WORK/$dir/5 more.test.sh" ;;
    deletes) g rm -q "$dir/1.test.sh" ;;
    mode) chmod +x "$WORK/$dir/1.test.sh" ;;
  esac
  lock_commit
  [ "$1" != pushed ] || g push -q origin "$BRANCH"
  is_lock_commit
  [ -z "$(git -C "$WORK" diff --name-only "$SHA^" "$SHA" -- . ":(exclude,literal)$dir")" ] \
    || fail "setup: the commit changes a file outside $dir"
  fx_lock 5
  [ "$(git -C "$ORIGIN" rev-parse -q --verify "refs/heads/$BRANCH")" = "$SHA" ] \
    || fail "origin's $BRANCH isn't at the lock commit $SHA"
  jq -e --arg l "factory-lock: $SHA" '[(.comments["5"] // [])[] | .body | split("\n")[0] | rtrimstr("\r")]
                                      | index($l) != null' "$FAKE_GH_STATE" >/dev/null \
    || fail "no comment 'factory-lock: $SHA' on issue 5: $(fx_comments 5)"
}

fx_save empty
for f in plain other-dir milestone; do
  fx_restore empty
  unset BRANCH
  setup_case "$f"
  fx_save "$f"
done

for c in $CODE_CASES; do
  ( hand_made "$c" ) || { echo "case: hand-made, $c" >&2; exit 1; }
done
for c in plain nested spaced deletes mode other-dir milestone pushed; do
  ( tests_only "$c" ) || { echo "case: tests only, $c" >&2; exit 1; }
done
exit 0
