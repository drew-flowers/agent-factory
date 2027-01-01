#!/usr/bin/env bash
# #719, criteria 1, 2, 4 and 10: into a milestone branch, the gate flags each rule line of the verdict comment, and
# posts the rules on the open milestone PR before it merges, once. A dry run posts and merges nothing.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/719-lib.sh"
ur_repo

# Criterion 1: no milestone PR.
ur_verdict "$RULE_ONE" "$RULE_TWO"
fx_gate 9
ur_expect_merged
ur_expect_flags "$FLAG_ONE" "$FLAG_TWO"

# Criterion 10: a dry run, with PR 20 open.
fx_restore ready
ur_verdict "$RULE_ONE" "$RULE_TWO"
ur_milestone_pr
: > "$FAKE_GH_LOG"
fx_gate 9 --dry-run
expect_status 0
expect_line "- $FLAG_ONE"
expect_line "- $FLAG_TWO"
expect_line "GATE: WOULD MERGE into milestone-7"
expect_no_writes

# Criterion 2: the comment on PR 20 comes before the merge.
fx_gate 9
ur_expect_merged
ur_expect_milestone_comment
ur_expect_flags "$FLAG_ONE" "$FLAG_TWO"
order="$(jq -r 'select((.method == "POST" and (.path | test("issues/20/comments"))) or (.path | test("pulls/9/merge")))
                | .method' "$FAKE_GH_LOG")"
[ "$order" = $'POST\nPUT' ] || fail "expected the comment on PR 20, then the merge, got: $order"

# Criterion 4: an earlier run posted the comment, and its merge failed.
fx_restore ready
ur_verdict "$RULE_ONE" "$RULE_TWO"
ur_milestone_pr
FAKE_GH_FAIL='^PUT .*pulls/9/merge' fx_gate 9
expect_status 1
state_is '.pulls["9"].merged == false'
ur_expect_milestone_comment
fx_gate 9
ur_expect_merged
[ "$(ur_count 20)" = 1 ] || fail "expected no second comment on PR 20, got $(ur_count 20) comments"
exit 0
