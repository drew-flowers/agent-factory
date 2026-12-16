#!/usr/bin/env bash
# #471: The gate fetches a PR whose pull ref GitHub didn't create (#268).
# - Given origin has no refs/pull/<n>/head, and the PR's head branch is in this repo and on origin, when
#   merge-gate.sh <n> runs, then it fetches that branch in place of the pull ref, and decides as it does with the
#   pull ref. That includes the tries again when the fetched tip isn't the PR's head sha, and the refusal
#   "fetched head doesn't match the PR" after them.
# - Given origin has no refs/pull/<n>/head, and the PR's head branch isn't on origin, or the PR's head is in another
#   repo, then the gate stops with "can't fetch PR <n>". The exception: when the PR is merged, and origin has neither
#   its pull ref nor its head branch, the gate fetches the PR's head sha from origin, and makes the calls that are
#   left, as for any merged PR. When that fetch fails, the gate stops with "can't fetch PR <n>".
# - Given that the fetch of the trunk or of the base fails, the gate stops with "can't fetch PR <n>".
# - Given origin has refs/pull/<n>/head, the gate fetches it and doesn't read the head branch.
# "Decides as it does" is checked by comparing the gate's whole output and exit status without the pull ref with
# its output and status with the pull ref. A fake sleep on PATH counts the tries again, so the test doesn't wait.
source "$(dirname "$0")/../lib/factory.sh"
fx_repo main off
fx_pr 471 9
# GitHub names the repo of the PR's head and of its base. This repo is o/r.
fx_state '.pulls["9"].head.repo = {full_name: "o/r"} | .pulls["9"].base.repo = {full_name: "o/r"}'
fx_save ready

# The stale fixture: the PR's head on GitHub is a newer commit than the tip of the branch and of the pull ref.
g switch -q "$BRANCH"
echo "more for #471" >> "$WORK/change-471.txt"
fx_commit_here "More for #471"
g push -q origin "HEAD:refs/heads/new-head-holder"
NEW_SHA="$(git -C "$WORK" rev-parse HEAD)"
g switch -q --detach origin/main
fx_state --arg sha "$NEW_SHA" --arg lock "$(fx_newest_lock 471)" \
  '.pulls["9"].head.sha = $sha | .comments["9"] = [{id: 1, body: "factory-verdict: pass \($sha) \($lock)"}]'
fx_save stale

# The fake tools, the waits and the kept results live outside $FX, so that fx_restore keeps them.
AUX="$(mktemp -d)"
trap 'rm -rf "$FX" "$AUX"' EXIT
mkdir -p "$AUX/bin"
# The fake sleep logs each wait. With MOVE_TO set, it also moves the PR's branch and the pull ref on origin to that
# commit, as a push that GitHub sees before the git server does.
cat > "$AUX/bin/sleep" <<EOF
#!/usr/bin/env bash
echo "\$1" >> "$AUX/slept"
if [ -n "\${MOVE_TO:-}" ]; then
  git -C "$ORIGIN" update-ref "refs/heads/$BRANCH" "\$MOVE_TO"
  if git -C "$ORIGIN" rev-parse -q --verify refs/pull/9/head >/dev/null; then
    git -C "$ORIGIN" update-ref refs/pull/9/head "\$MOVE_TO"
  fi
fi
exit 0
EOF
chmod +x "$AUX/bin/sleep"

no_pull_ref() { git -C "$ORIGIN" update-ref -d refs/pull/9/head || fail "delete the pull ref"; }
set_branch() { git -C "$ORIGIN" update-ref "refs/heads/$BRANCH" "$1" || fail "move the branch"; }
del_branch() { git -C "$ORIGIN" update-ref -d "refs/heads/$BRANCH" || fail "delete the branch"; }
# gate_sleeping: run the gate dry, with the fake sleep, and keep the output, the status and the waits.
gate_sleeping() {
  : > "$AUX/slept"
  PATH="$AUX/bin:$PATH" fx_gate 9 --dry-run
  printf 'exit %s\n' "$STATUS" >> "$OUT"
}
# keep <name>: keep the last run's output and waits as the result with the pull ref.
keep() { cp "$OUT" "$AUX/$1.out"; cp "$AUX/slept" "$AUX/$1.slept"; }
# same_as <name> <what>: the last run's output, status and waits are those of the run kept as <name>.
same_as() {
  diff "$AUX/$1.out" "$OUT" > "$AUX/diff" || fail "$2: the gate decided otherwise than with the pull ref: $(cat "$AUX/diff")"
  diff "$AUX/$1.slept" "$AUX/slept" > "$AUX/diff" \
    || fail "$2: the gate tried again otherwise than with the pull ref: $(cat "$AUX/diff")"
}
cant_fetch() {
  expect_status 1
  expect_line "can't fetch PR 9"
  if grep -q '^GATE: ' "$OUT"; then fail "$1: the gate decided, but it can't fetch the PR"; fi
}

# The ready PR with the pull ref: the result to match.
fx_restore ready
gate_sleeping
grep -q "^GATE: " "$OUT" || fail "the gate gave no decision for the ready PR"
if grep -qF "fetched head doesn't match the PR" "$OUT"; then fail "the ready PR's head doesn't match"; fi
keep ready

# Criterion 4: with the pull ref, the gate doesn't read the head branch, wherever the branch is.
fx_restore ready
set_branch "$(git -C "$ORIGIN" rev-parse refs/heads/main)"
gate_sleeping
same_as ready "the pull ref, and the branch at another commit"
fx_restore ready
del_branch
gate_sleeping
same_as ready "the pull ref, and no branch on origin"

# Criterion 1: with no pull ref, the branch at the PR's head gives the same decision.
fx_restore ready
no_pull_ref
gate_sleeping
same_as ready "no pull ref, and the branch at the PR's head"

# Criterion 1: the fetched tip isn't the PR's head, and it never becomes it: the same tries, then the same refusal.
fx_restore stale
gate_sleeping
expect_output "- fetched head doesn't match the PR"
[ -s "$AUX/slept" ] || fail "the gate didn't try again with the pull ref"
keep stale
fx_restore stale
no_pull_ref
gate_sleeping
same_as stale "no pull ref, and the branch behind the PR's head"

# Criterion 1: the fetched tip isn't the PR's head at first, and it becomes it while the gate tries again.
fx_restore stale
MOVE_TO="$NEW_SHA" gate_sleeping
if grep -qF "fetched head doesn't match the PR" "$OUT"; then fail "the gate didn't fetch the pull ref again"; fi
[ -s "$AUX/slept" ] || fail "the gate didn't try again with the pull ref"
keep moved
fx_restore stale
no_pull_ref
MOVE_TO="$NEW_SHA" gate_sleeping
same_as moved "no pull ref, and the branch that reaches the PR's head while the gate tries again"

# Criterion 2: no pull ref, and the branch isn't on origin.
fx_restore ready
no_pull_ref
del_branch
gate_sleeping
cant_fetch "no pull ref and no branch"

# Criterion 2: no pull ref, and the PR's head is in another repo, although this repo has a branch of that name at
# the PR's head. A fork that GitHub no longer has gives a head repo of null.
for repo in '{full_name: "fork/r"}' '{full_name: "o/r-fork"}' 'null'; do
  fx_restore ready
  no_pull_ref
  fx_state ".pulls[\"9\"].head.repo = $repo"
  gate_sleeping
  cant_fetch "no pull ref, and the head repo $repo"
done

# Criterion 2's exception: the PR is merged, and origin has neither its pull ref nor its head branch, as after the
# gate merged it and deleted the branch. The gate fetches the PR's head sha, makes the calls that are left, and
# decides as it does with the pull ref: the same output and status, and the same state of GitHub after it.
merged() { fx_state '.pulls["9"].merged = true | .pulls["9"].state = "closed"'; }
# gate_merged: run the gate, not dry, so that it makes the calls after the merge. Keep the state of GitHub after it.
gate_merged() {
  PATH="$AUX/bin:$PATH" fx_gate 9
  printf 'exit %s\n' "$STATUS" >> "$OUT"
  jq -S 'del(.pulls["9"].head)' "$FAKE_GH_STATE" > "$AUX/state"
}
fx_restore ready
merged
gate_merged
expect_line "GATE: ALREADY MERGED"
expect_line "exit 0"
state_is '.issues["471"].labels | map(.name) | index("factory:review") | not'
cp "$OUT" "$AUX/merged.out"; cp "$AUX/state" "$AUX/merged.state"
# The fixture for the exception, made once: merged, no pull ref, no branch, and the clone made again from origin
# over git's transport, so that it holds only what origin's refs reach. A commit that only the PR's head sha names
# is then on origin, and not in the clone. Only GitHub's state differs between the cases.
fx_restore ready
merged
no_pull_ref
del_branch
rm -rf "$WORK"
git clone -q --no-local "$ORIGIN" "$WORK" 2>/dev/null || fail "clone origin again"
fx_save gone
for head in branch fork; do
  fx_restore gone
  [ "$head" = branch ] || fx_state '.pulls["9"].head.repo = {full_name: "fork/r"}'
  ! git -C "$WORK" cat-file -e "$HEAD_SHA^{commit}" 2>/dev/null || fail "the clone holds the PR's head before the gate"
  gate_merged
  diff "$AUX/merged.out" "$OUT" > "$AUX/diff" \
    || fail "merged, no pull ref and no branch ($head): the gate decided otherwise than with the pull ref: $(cat "$AUX/diff")"
  diff "$AUX/merged.state" "$AUX/state" > "$AUX/diff" \
    || fail "merged, no pull ref and no branch ($head): the calls after the merge differ from those with the pull ref: $(cat "$AUX/diff")"
done

# Criterion 2's exception: the fetch of the PR's head sha fails, such as for a commit that origin no longer has.
missing="$(git hash-object --stdin <<<"a commit that origin doesn't have")"
fx_restore gone
fx_state --arg sha "$missing" '.pulls["9"].head.sha = $sha'
gate_merged
cant_fetch "merged, no pull ref, no branch, and origin hasn't the head sha"
state_is '.issues["471"].labels | map(.name) | index("factory:review")'

# Criterion 3: the base isn't on origin, with the pull ref and without it.
for ref in with without; do
  fx_restore ready
  [ "$ref" = with ] || no_pull_ref
  fx_state '.pulls["9"].base.ref = "milestone-99"'
  gate_sleeping
  cant_fetch "the base isn't on origin, $ref the pull ref"
done

# Criterion 3: the trunk leaves origin after the gate found it, before its fetch with the PR. A gh in front of the
# fake one deletes it on the gate's first call.
cat > "$AUX/bin/gh" <<EOF
#!/usr/bin/env bash
git -C "$ORIGIN" update-ref -d refs/heads/main 2>/dev/null
exec "$ROOT/test/lib/bin/gh" "\$@"
EOF
chmod +x "$AUX/bin/gh"
for ref in with without; do
  fx_restore ready
  [ "$ref" = with ] || no_pull_ref
  gate_sleeping
  cant_fetch "the trunk's fetch fails, $ref the pull ref"
done
exit 0
