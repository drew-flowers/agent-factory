#!/usr/bin/env bash
# #120: Given a clone with tags of its own, when the gate runs, then it moves none of them and deletes none of
# them.
# "The clone" is the clone where the gate runs. Its tags: lock tags that origin doesn't have, a lock tag that
# origin has at another commit, and tags that aren't locks, which origin doesn't have, has at another commit,
# or has at the same commit. Some are plain and some are annotated. The gate runs with --dry-run, and then for
# real, and each run must come to its decision from origin's lock: the PR is ready and AUTO_MERGE is on, so it
# merges. The rule: the gate keeps origin's lock tags in refs of its own, not in the clone's tags.
source "$(dirname "$0")/../lib/factory.sh"

# clone_tags: each of the clone's tags, a line each: its name, the object that the ref points at, and its commit.
clone_tags() {
  git -C "$WORK" for-each-ref --format='%(refname) %(objectname) %(*objectname)' refs/tags || fail "can't list the tags"
}

# kept <tags before>: every tag from before the run is still there, at the same object.
kept() {
  local now line
  now="$(clone_tags)"
  while IFS= read -r line; do
    grep -qxF -- "$line" <<<"$now" || fail "the gate moved or deleted a tag of the clone. Before: $line. Now: $(grep -F -- "${line%% *} " <<<"$now")"
  done <<<"$1"
}

fx_repo main on
fx_issue_branch 5
# Origin's tags at main's commit: v-same, which the clone has too, and v-moved and acceptance/7, which the clone
# will have at another commit. They are made on origin alone, and the clone doesn't fetch after this.
g tag v-same; g push -q origin refs/tags/v-same
git -C "$WORK" push -q origin "HEAD:refs/tags/v-moved" 2>/dev/null || fail "setup: push v-moved"
git -C "$WORK" push -q origin "HEAD:refs/tags/acceptance/7" 2>/dev/null || fail "setup: push acceptance/7"
fx_write_test 5 'exit 0'
fx_commit_here "Add acceptance tests for #5"
# The lock is on origin only.
git -C "$WORK" push -q origin "HEAD:refs/tags/acceptance/5" 2>/dev/null || fail "setup: push acceptance/5"
echo "change for #5" > "$WORK/change-5.txt"
fx_commit_here "Implement #5"

# The clone's own tags, all at the PR's head, where origin has none of them.
g tag acceptance/5                              # origin has it at the commit before
g tag -a acceptance/5.1 -m "acceptance/5.1"     # only the clone has it
g tag acceptance/5.2                            # only the clone has it
g tag -a acceptance/7 -m "acceptance/7"         # another issue's lock: origin has it at another commit
g tag acceptance/8                              # another issue's lock: only the clone has it
g tag v-own                                     # only the clone has it
g tag -a v-own-annotated -m "v-own-annotated"   # only the clone has it
g tag v-moved                                   # origin has it at another commit
fx_pr_open 5 9

before="$(clone_tags)"
[ "$(grep -c . <<<"$before")" = 9 ] || fail "setup: expected 9 tags in the clone, got: $before"
[ "$(fx_tag acceptance/5)" != "$(git -C "$WORK" rev-parse 'refs/tags/acceptance/5^{commit}')" ] \
  || fail "setup: the clone's acceptance/5 is origin's"
for t in v-moved acceptance/7; do
  [ -n "$(fx_tag "$t")" ] || fail "setup: origin has no tag $t"
  [ "$(fx_tag "$t")" != "$(git -C "$WORK" rev-parse "refs/tags/$t^{commit}")" ] || fail "setup: the clone's $t is origin's"
done
[ "$(fx_tag v-same)" = "$(git -C "$WORK" rev-parse 'refs/tags/v-same^{commit}')" ] || fail "setup: v-same differs"

fx_gate 9 --dry-run
expect_status 0
expect_line "GATE: WOULD MERGE into main"
kept "$before"

fx_gate 9
expect_status 0
expect_line "GATE: MERGED into main"
kept "$before"

# Origin's tags are as they were too.
[ "$(fx_tag acceptance/5)" = "$(git -C "$ORIGIN" rev-parse "$HEAD_SHA^")" ] || fail "origin's acceptance/5 moved"
[ -z "$(fx_tag acceptance/5.1)$(fx_tag acceptance/5.2)$(fx_tag acceptance/8)$(fx_tag v-own)" ] \
  || fail "the gate pushed a tag of the clone to origin"
exit 0
