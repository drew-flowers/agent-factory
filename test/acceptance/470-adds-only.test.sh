#!/usr/bin/env bash
# #470: Given a first lock's commit that only adds files in ACCEPTANCE_DIR, lock-tests.sh and the lock workflow's
# script lock it as they do before this issue.
# main holds earlier tests in ACCEPTANCE_DIR, as in a project that has used the factory: 1.test.sh, 3.test.sh,
# "a b.test.sh", "-x.test.sh" and deep/2.test.sh. The commit adds issue 5's tests next to them: 5.test.sh,
# "5 b.test.sh", "-5.test.sh", deep/5.test.sh and a new folder's new/5.test.sh. It leaves each earlier test as it is.
# "Lock it": lock-tests.sh exits 0 and prints "locked: acceptance/5", and the workflow's script, which runs when
# lock-tests.sh posts its comment, made the tag acceptance/5 at the commit and replied nothing.
# The cases: lock-tests.sh commits the staged tests, with each of the two workflow files; and the commit is on the
# branch already, made by hand, with the template. Each case starts from the saved fixture "earlier", made by
# earlier_tests in 470-lib.sh.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/123-lib.sh"
source "$(dirname "$0")/470-lib.sh"

# locked <way> <workflow>: from the fixture, add issue 5's tests in the way, staged or committed, run lock-tests.sh
# with <workflow> installed, and expect the lock.
locked() {
  local f sha
  fx_restore earlier
  mkdir -p "$WORK/test/acceptance/new"
  for f in 5 "5 b" -5 deep/5 new/5; do printf '#!/usr/bin/env bash\nexit 0\n' > "$WORK/test/acceptance/$f.test.sh"; done
  [ "$1" = staged ] || fx_commit_here "Add acceptance tests for #5"
  FAKE_GH_ACTIONS="$2" fx_lock
  expect_status 0
  expect_line "locked: acceptance/5"
  sha="$(git -C "$WORK" rev-parse HEAD)"
  [ "$(git -C "$WORK" log -1 --format=%s)" = "Add acceptance tests for #5" ] || fail "HEAD isn't the lock commit"
  [ "$(git -C "$WORK" rev-list --count HEAD --not origin/main)" = 1 ] || fail "the lock commit isn't the only one"
  [ "$(git -C "$WORK" diff --name-status "$sha^" "$sha" | cut -c1 | sort -u)" = A ] \
    || fail "the lock commit doesn't only add files: $(git -C "$WORK" diff --name-status "$sha^" "$sha")"
  [ "$(fx_tag acceptance/5)" = "$sha" ] || fail "origin has no tag acceptance/5 at $sha"
  [ "$(fx_comments 5 | wc -l | tr -d ' ')" = 1 ] || fail "expected only the lock comment, got: $(fx_comments 5)"
}

fx_repo main on
earlier_tests
fx_save earlier

( locked staged "$LOCK_WORKFLOW" ) || { echo "case: staged, the template" >&2; exit 1; }
( locked staged "$ROOT/.github/workflows/factory-lock.yml" ) || { echo "case: staged, this repo's copy" >&2; exit 1; }
( locked committed "$LOCK_WORKFLOW" ) || { echo "case: committed, the template" >&2; exit 1; }
exit 0
