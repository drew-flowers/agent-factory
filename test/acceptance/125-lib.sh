# shellcheck shell=bash
# For the #125 tests. Source it after test/lib/factory.sh.

# tag_fetching_clone: make the clone a tag-fetching clone. Its remote.origin.tagOpt is --tags. Origin gets the
# tags v1 (plain) and v2 (annotated) at main's commit, and the clone has its own v1 (plain) and v2 (annotated) at
# another commit, which no branch holds. A plain fetch in the clone then fails. Sets CLONE_TAGS: the clone's v1
# and v2, a line each, as clone_tags prints them.
tag_fetching_clone() {
  local at other
  at="$(git -C "$ORIGIN" rev-parse refs/heads/main)" || fail "setup: origin has no main"
  git -C "$ORIGIN" tag v1 "$at" || fail "setup: origin's v1"
  git -C "$ORIGIN" tag -a v2 -m "origin's v2" "$at" || fail "setup: origin's v2"
  other="$(git -C "$WORK" commit-tree "$at^{tree}" -p "$at" -m "Not on origin")" || fail "setup: commit-tree"
  g tag v1 "$other"
  g tag -a v2 -m "the clone's v2" "$other"
  g config remote.origin.tagOpt --tags
  CLONE_TAGS="$(clone_tags)"
  [ "$(grep -c . <<<"$CLONE_TAGS")" = 2 ] || fail "setup: expected the clone's v1 and v2, got: $CLONE_TAGS"
  [ "$(git -C "$WORK" rev-parse 'refs/tags/v1^{commit}')" != "$at" ] || fail "setup: the clone's v1 is origin's"
  [ "$(git -C "$WORK" rev-parse 'refs/tags/v2^{commit}')" != "$at" ] || fail "setup: the clone's v2 is origin's"
  ! git -C "$WORK" fetch -q --dry-run origin main >/dev/null 2>&1 || fail "setup: a fetch in the clone doesn't fail"
}

# clone_tags: the clone's v1 and v2, a line each: the ref's name, the object it points at, and its commit.
clone_tags() {
  git -C "$WORK" for-each-ref --format='%(refname) %(objectname) %(*objectname)' refs/tags/v1 refs/tags/v2
}

# expect_tags_kept: the clone's v1 and v2 are as tag_fetching_clone left them.
expect_tags_kept() {
  local now
  now="$(clone_tags)"
  [ "$now" = "$CLONE_TAGS" ] || fail "the clone's tags changed. Before: $CLONE_TAGS. Now: $now"
}

# empty_patch_pr: with a repo from fx_repo with AUTO_MERGE on, PR 9 for the risk:low issue 5. Its first commit
# locks the tests, and is the earlier head, with a pass verdict. Its second commit, the head, deletes the tests
# again, so the head has main's tree. The only verdict is the one for the earlier head. Sets OLD_HEAD and HEAD_SHA.
empty_patch_pr() {
  fx_issue_branch 5
  fx_write_test 5 'exit 0'
  fx_commit_here "Add acceptance tests for #5"
  fx_lock_ref tag acceptance/5
  OLD_HEAD="$(git -C "$WORK" rev-parse HEAD)"
  g rm -q -r test
  fx_commit_here "Remove the tests again"
  fx_pr_open 5 9
  [ "$(git -C "$WORK" rev-parse "$HEAD_SHA^{tree}")" = "$(git -C "$WORK" rev-parse 'origin/main^{tree}')" ] \
    || fail "setup: the head doesn't have main's tree"
  fx_verdicts 9 "factory-verdict: pass $OLD_HEAD acceptance/5"
}

# old_git: put a git first on PATH that is the real one, but for patch-id --verbatim prints its usage and exits
# 129, as git 2.38 does.
old_git() {
  FX_REAL_GIT="$(command -v git)"; export FX_REAL_GIT
  mkdir -p "$FX/old-git"
  printf '%s\n' '#!/usr/bin/env bash' \
    'case " $* " in *" patch-id "*"--verbatim "*) echo "usage: git patch-id [--stable | --unstable]" >&2; exit 129 ;; esac' \
    'exec "$FX_REAL_GIT" "$@"' > "$FX/old-git/git"
  chmod +x "$FX/old-git/git"
  PATH="$FX/old-git:$PATH"
  ! git patch-id --verbatim < /dev/null > /dev/null 2>&1 || fail "setup: the old git has patch-id --verbatim"
}

# MESSAGE_239: the gate's message about git 2.39, as a grep -E pattern.
# shellcheck disable=SC2034
MESSAGE_239='git 2\.39'
