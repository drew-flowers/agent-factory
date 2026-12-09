# shellcheck shell=bash
# For the #324 tests. Source it after test/lib/factory.sh.
# The issue is 5, and its PR is 9 (fx_pr). The repo has CI: one active GitHub Actions workflow. A gh on PATH in front
# of the fake gh (324-gh.py) plays the repo's workflow runs, which GitHub lists at GET actions/runs.
# "<commit> had a CI run": a workflow run of that workflow on the commit, on a branch, and its check run on the
# commit, as GitHub Actions makes them.

# shellcheck disable=SC2034 # The tests that source this read CIWAIT.
CIWAIT="$ROOT/skills/work-issue/tools/ci-wait.sh"

# ci_gh: the gh in front of the fake gh, on PATH, with no workflow runs yet, and the repo's one active workflow.
# Run it after fx_repo.
ci_gh() {
  export FX324="$FX/324"
  mkdir -p "$FX324/bin"
  echo '[]' > "$FX324/runs.json"
  printf '#!/usr/bin/env bash\nexec python3 "%s" "$@"\n' "$ROOT/test/acceptance/324-gh.py" > "$FX324/bin/gh"
  chmod +x "$FX324/bin/gh"
  export PATH="$FX324/bin:$PATH"
  fx_state '.workflows = [{id: 1, name: "check", path: ".github/workflows/check.yml", state: "active"}]'
}

# ci_pr [AUTO_MERGE]: a repo with CI and a ready PR 9 (fx_pr), whose head (HEAD_SHA) has no CI run yet.
ci_pr() {
  fx_repo main "${1:-on}"
  ci_gh
  fx_pr 5 9
}

# ran <sha> <branch> [conclusion] [event]: commit <sha> had a CI run on <branch> that ended with <conclusion>
# (success unless given), for <event> (pull_request unless given).
ran() {
  local con="${3:-success}" ev="${4:-pull_request}"
  jq --arg sha "$1" --arg br "$2" --arg con "$con" --arg ev "$ev" \
    '. + [{id: (length + 1), name: "check", head_sha: $sha, head_branch: $br, event: $ev,
           status: "completed", conclusion: $con}]' "$FX324/runs.json" > "$FX324/runs.tmp" \
    && mv "$FX324/runs.tmp" "$FX324/runs.json" || fail "can't add a workflow run"
  fx_check_runs "$1" "[{\"name\": \"check\", \"status\": \"completed\", \"conclusion\": \"$con\"}]"
}

# gone_head <issue>: print a commit that was an earlier head of the issue's PR, before a force push replaced it: a
# commit that the branch no longer holds.
gone_head() {
  g switch -q --detach "origin/issue-$1-change"
  echo "a head that a force push replaced" > "$WORK/gone-$1.txt"
  g add -A
  g commit -q -m "A head that a force push replaced"
  git -C "$WORK" rev-parse HEAD
  g switch -q --detach origin/main
}

# base_and_other_branch_ran: commits that aren't heads of PR 9 had CI runs: the base branch's commit, and the head
# of another branch.
base_and_other_branch_ran() {
  ran "$(git -C "$ORIGIN" rev-parse refs/heads/main)" main
  ran "$(git -C "$ORIGIN" rev-parse refs/heads/main)" main failure push
  ran 1111111111111111111111111111111111111111 issue-6-other
}

# run_ciwait <start>: run ci-wait.sh on PR 9 with FACTORY_CI_START=<start>, FACTORY_CI_POLL=1 and
# FACTORY_CI_WAIT=120. Sets STATUS and TOOK, the seconds it took; the output is in $OUT.
run_ciwait() {
  local start=$SECONDS
  STATUS=0
  (cd "$WORK" && FACTORY_CI_POLL=1 FACTORY_CI_WAIT=120 FACTORY_CI_START="$1" bash "$CIWAIT" 9) > "$OUT" 2>&1 \
    || STATUS=$?
  TOOK=$((SECONDS - start))
}
