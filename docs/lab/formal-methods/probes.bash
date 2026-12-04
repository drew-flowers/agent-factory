#!/usr/bin/env bash
# Run the real scripts against the states the models found. Each probe prints what the scripts did.
#   bash docs/lab/formal-methods/probes.bash        from the product checkout's root
# Uses the product's own test helpers and fake gh (test/lib), on a throwaway repo per probe.
LIB="$PWD/test/lib/factory.sh"
probe() { echo; echo "## $1"; }
show() { sed 's/^/    /' "$OUT"; echo "    exit status: $STATUS"; }
pr_head() { # pr_head <pr>: move the fake PR's head to the clone's HEAD, keeping its comments
  g push -q origin "$BRANCH"
  HEAD_SHA="$(git -C "$WORK" rev-parse HEAD)"
  git -C "$ORIGIN" update-ref "refs/pull/$1/head" "$HEAD_SHA"
  fx_state --arg pr "$1" --arg sha "$HEAD_SHA" '.pulls[$pr].head.sha = $sha'
  g switch -q --detach origin/main
}

( source "$LIB"; probe "P1 A white-space change after the pass verdict"
  fx_repo main on
  fx_issue_branch 5; fx_write_test 5 'exit 0'; fx_commit_here "Add acceptance tests for #5"
  g tag acceptance/5; g push -q origin refs/tags/acceptance/5
  printf 'def allowed(user):\n    if user.admin:\n        log(user)\n        return True\n    return False\n' > "$WORK/app.py"
  fx_commit_here "Implement #5"; fx_pr_open 5 9; judged="$HEAD_SHA"
  g switch -q "$BRANCH"
  printf 'def allowed(user):\n    if user.admin:\n        log(user)\n    return True\n    return False\n' > "$WORK/app.py"
  fx_commit_here "Tidy"; pr_head 9
  echo "    the verdict names $judged; the head is now $HEAD_SHA"
  echo "    the change since the verdict:"; git -C "$WORK" diff "$judged" "$HEAD_SHA" | grep '^[-+] ' | sed 's/^/      /'
  fx_gate 9; show; state_is '.pulls["9"].merged == true' && echo "    merged: yes" )

( source "$LIB"; probe "P2 A lock tag made after the verdict"
  fx_repo main on
  fx_issue_branch 5; fx_write_test 5 '[ "$(cat out.txt)" = 4 ]'; fx_commit_here "Add acceptance tests for #5"
  g tag acceptance/5; g push -q origin refs/tags/acceptance/5
  echo 5 > "$WORK/out.txt"; fx_write_test 5 '[ "$(cat out.txt)" = 5 ]'   # the code is wrong, and the test is bent to fit
  fx_commit_here "Implement #5"; fx_pr_open 5 9
  fx_gate 9; echo "    the gate, before:"; show
  (cd "$WORK" && gh api "repos/{owner}/{repo}/issues/5/comments" -f body="factory-lock: $HEAD_SHA" >/dev/null)
  echo "    after a comment 'factory-lock: <head>' on the issue, origin has: $(git -C "$ORIGIN" tag -l 'acceptance/*' | tr '\n' ' ')"
  fx_gate 9; echo "    the gate, after:"; show; state_is '.pulls["9"].merged == true' && echo "    merged: yes" )

( source "$LIB"; probe "P3 Code written before the tests"
  fx_repo main on
  fx_issue_branch 5; echo code > "$WORK/change.txt"; fx_commit_here "Implement #5"
  fx_write_test 5 'exit 0'; fx_commit_here "Add acceptance tests for #5"
  g tag acceptance/5; g push -q origin refs/tags/acceptance/5
  fx_pr_open 5 9
  git -C "$WORK" log --format='    %s' "origin/main..$HEAD_SHA"
  fx_gate 9; show )

( source "$LIB"; probe "P4 The gate's call that closes the issue fails"
  fx_repo; fx_branch milestone-1
  fx_pr 5 9 milestone-1; fx_state '.issues["5"].milestone = {number: 1}'
  mkdir "$FX/shim"; real="$ROOT/test/lib/bin/gh"
  printf '#!/usr/bin/env bash\ncase "$*" in *"-X PATCH"*"/issues/5"*) echo "gh: Bad Gateway (HTTP 502)" >&2; exit 1 ;; esac\nexec "%s" "$@"\n' "$real" > "$FX/shim/gh"
  chmod +x "$FX/shim/gh"
  PATH="$FX/shim:$PATH" fx_gate 9; show
  echo "    issue 5 is now: $(jq -c '.issues["5"] | {state, labels: [.labels[].name]}' "$FAKE_GH_STATE")"
  echo "    PR 9 is now: $(jq -c '.pulls["9"] | {state, merged}' "$FAKE_GH_STATE")"
  probe "P5 A later session runs the gate on that PR, with factory:review still on the issue"
  fx_state '.issues["5"].labels += [{name: "factory:review"}]'
  fx_gate 9; show )

( source "$LIB"; probe "P7 A lock tag that exists only in the clone the gate runs in"
  fx_repo main on
  fx_issue_branch 5; fx_write_test 5 '[ "$(cat out.txt)" = 4 ]'; fx_commit_here "Add acceptance tests for #5"
  g tag acceptance/5; g push -q origin refs/tags/acceptance/5
  echo 5 > "$WORK/out.txt"; fx_write_test 5 '[ "$(cat out.txt)" = 5 ]'
  fx_commit_here "Implement #5"; fx_pr_open 5 9
  fx_gate 9; echo "    the gate, before:"; show
  git -C "$WORK" tag acceptance/5.1 "$HEAD_SHA"
  echo "    after 'git tag acceptance/5.1 <head>' in the clone, with no push. origin has: $(git -C "$ORIGIN" tag -l 'acceptance/*' | tr '\n' ' ')"
  fx_gate 9; echo "    the gate, after:"; show )

( source "$LIB"; probe "P6 lock-tests.sh again, after code is committed and no tag came"
  fx_repo; unset FAKE_GH_ACTIONS
  fx_issue_branch 5; fx_write_test 5 'exit 1'
  FACTORY_LOCK_WAIT=0 fx_lock; echo "    first run:"; show
  echo code > "$WORK/change.txt"; fx_commit_here "Implement #5"
  FACTORY_LOCK_WAIT=0 fx_lock; echo "    second run:"; show )
exit 0
