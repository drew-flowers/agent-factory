#!/usr/bin/env bash
# #27: Given an otherwise ready PR with one fault in its shape, when the gate runs, then it exits 1 and gives one
# reason, the fault's:
# - its base gained a commit after the branch was cut: "- branch is behind main: rebase it"
# - its body closes #55, which isn't its issue #5: "- PR body doesn't close #5"
# - its branch isn't named issue-<N>-...: "- branch isn't named issue-<N>-..."
# - its head on the fake GitHub differs from the head the gate fetches: "- fetched head doesn't match the PR"
# - it is a draft: "- PR is a draft"
# - it is closed: "- PR isn't open"
# - it targets main, and issue #5 is in milestone 2: "- PR targets main, but issue #5 belongs on milestone-2"
# Given the head that differs and no FACTORY_GATE_RETRY_WAIT, the gate waits at least 12 seconds in all before it
# refuses, and its output is the same as with FACTORY_GATE_RETRY_WAIT=0. A fake sleep on PATH counts the wait,
# so the test doesn't wait.
source "$(dirname "$0")/../lib/factory.sh"
fx_repo main on
fx_save repo

BRANCH="change-for-5"
g fetch -q origin
g switch -q -c "$BRANCH" origin/main
fx_write_test 5 'exit 0'
fx_commit_here "Add acceptance tests for #5"
g tag acceptance/5
g push -q origin refs/tags/acceptance/5
echo "change for #5" > "$WORK/change-5.txt"
fx_commit_here "Implement #5"
fx_pr_open 5 9
fx_save badname

fx_restore repo
fx_pr 5 9
fx_save ready

g switch -q "$BRANCH"
echo "more for #5" >> "$WORK/change-5.txt"
fx_commit_here "More for #5"
g push -q origin "$BRANCH"
HEAD_SHA="$(git -C "$WORK" rev-parse HEAD)"
g switch -q --detach origin/main
fx_state --arg sha "$HEAD_SHA" --arg lock "$(fx_newest_lock 5)" \
  '.pulls["9"].head.sha = $sha | .comments["9"] = [{id: 1, body: "factory-verdict: pass \($sha) \($lock)"}]'
fx_save stale

fx_restore ready
echo "a newer change on main" > "$WORK/newer.txt"
fx_commit_here "A newer change on main"
g push -q origin HEAD:main
fx_gate 9 --dry-run
expect_one_refusal "- branch is behind main: rebase it"

# shape <jq edit of the state> <reason>: the ready PR, with the edit, gets the one reason.
shape() {
  fx_restore ready
  fx_state "$1"
  fx_gate 9 --dry-run
  expect_one_refusal "$2"
}
shape '.pulls["9"].body = "Closes #55"' "- PR body doesn't close #5"
shape '.pulls["9"].draft = true' "- PR is a draft"
shape '.pulls["9"].state = "closed"' "- PR isn't open"
shape '.issues["5"].milestone = {number: 2, title: "Two"}' "- PR targets main, but issue #5 belongs on milestone-2"

fx_restore badname
fx_gate 9 --dry-run
expect_one_refusal "- branch isn't named issue-<N>-..."

fx_restore stale
FACTORY_GATE_RETRY_WAIT=0 fx_gate 9 --dry-run
expect_one_refusal "- fetched head doesn't match the PR"

fx_restore stale
mkdir -p "$FX/fake-sleep"
printf '#!/usr/bin/env bash\necho "$1" >> "%s"\n' "$FX/slept" > "$FX/fake-sleep/sleep"
chmod +x "$FX/fake-sleep/sleep"
: > "$FX/slept"
unset FACTORY_GATE_RETRY_WAIT
PATH="$FX/fake-sleep:$PATH" fx_gate 9 --dry-run
expect_one_refusal "- fetched head doesn't match the PR"
waited="$(awk '{ s += $1 } END { print s + 0 }' "$FX/slept")"
awk -v w="$waited" 'BEGIN { exit !(w >= 12) }' || fail "the gate waited ${waited} s in all without FACTORY_GATE_RETRY_WAIT"
cp "$OUT" "$FX/out-waited"
FACTORY_GATE_RETRY_WAIT=0 fx_gate 9 --dry-run
diff "$FX/out-waited" "$OUT" > "$FX/out-diff" || fail "the output differs with FACTORY_GATE_RETRY_WAIT=0: $(cat "$FX/out-diff")"
