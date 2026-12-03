#!/usr/bin/env bash
# The verifier's probe B on PR 48: main holds the gate's scripts and a check that fails, and milestone-1 is cut
# after that. A PR into milestone-1 changes trunk.sh to print its own branch, and changes the check to pass.
# A gate run from a worktree of the PR must refuse and name trunk.sh, not judge the PR by the PR's own config
# and check. It makes no write to GitHub.
source "$(dirname "$0")/../lib/factory.sh"
fx_repo main on
fx_check main fail
fx_trunk_holds_gate
fx_branch milestone-1 main
fx_issue_branch 5 milestone-1
fx_write_test 5 'exit 0'
fx_commit_here "Add acceptance tests for #5"
fx_lock_ref branch acceptance/5
printf '#!/usr/bin/env bash\necho %s\n' "$BRANCH" > "$WORK/skills/work-issue/tools/trunk.sh"
printf '#!/usr/bin/env bash\nexit 0\n' > "$WORK/.factory/check.sh"
fx_commit_here "Implement #5"
fx_pr_open 5 9 milestone-1
fx_state '.issues["5"].milestone = {number: 1, title: "One"}'
git -C "$WORK" worktree add -q --detach "$FX/prgate" "$HEAD_SHA" >/dev/null 2>&1 || fail "worktree of the PR"
: > "$FAKE_GH_LOG"
GATE="$FX/prgate/skills/work-issue/tools/merge-gate.sh" fx_gate 9
expect_status 1
expect_line "GATE: NOT READY"
grep -F "trunk.sh" "$OUT" | grep -qw main || fail "no line names main and trunk.sh"
grep -q "check: pass" "$OUT" && fail "the gate ran the PR's check"
expect_no_writes
state_is '.pulls["9"].merged == false'
