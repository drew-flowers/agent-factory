#!/usr/bin/env bash
# The gate moves and deletes none of the clone's tags (#120), whatever the clone's git settings say about tags:
# prune tags, or mirror origin's tags over the clone's. It still reads the lock from origin.
# One kind of setting at a time, then all of them. The PR is ready and AUTO_MERGE is on, so it would merge.
source "$(dirname "$0")/../lib/factory.sh"

clone_tags() { git -C "$WORK" for-each-ref --format='%(refname) %(objectname)' refs/tags; }

# run_case <setting>...: each setting is "<key> <value>", added to the clone's git config.
run_case() {
  ( source "$(dirname "$0")/../lib/factory.sh"
    fx_repo main on
    fx_issue_branch 5
    git -C "$WORK" push -q origin "HEAD:refs/tags/v-moved" 2>/dev/null || fail "setup: push v-moved"
    fx_write_test 5 'exit 0'
    fx_commit_here "Add acceptance tests for #5"
    git -C "$WORK" push -q origin "HEAD:refs/tags/acceptance/5" 2>/dev/null || fail "setup: push acceptance/5"
    echo "change for #5" > "$WORK/change-5.txt"
    fx_commit_here "Implement #5"
    # The clone's own tags: origin has the first two at another commit, and doesn't have the others.
    g tag acceptance/5
    g tag v-moved
    g tag -a acceptance/5.1 -m "acceptance/5.1"
    g tag v-own
    fx_pr_open 5 9
    for s in "$@"; do g config --add "${s%% *}" "${s#* }"; done
    before="$(clone_tags)"
    [ "$(grep -c . <<<"$before")" = 4 ] || fail "setup: expected 4 tags in the clone, got: $before"
    fx_gate 9 --dry-run
    expect_status 0
    expect_line "GATE: WOULD MERGE into main"
    now="$(clone_tags)"
    while IFS= read -r line; do
      grep -qxF -- "$line" <<<"$now" || fail "the gate moved or deleted a tag of the clone: $line. Now: $now"
    done <<<"$before"
  ) || { echo "with the settings: $*" >&2; exit 1; }
}
run_case "fetch.prune true" "fetch.pruneTags true"
run_case "remote.origin.prune true" "remote.origin.pruneTags true"
run_case "remote.origin.fetch +refs/tags/*:refs/tags/*"
run_case "fetch.prune true" "fetch.pruneTags true" "remote.origin.prune true" "remote.origin.pruneTags true" \
  "remote.origin.fetch +refs/tags/*:refs/tags/*"
exit 0
