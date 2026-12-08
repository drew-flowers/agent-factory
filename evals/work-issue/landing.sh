# shellcheck shell=bash
# For the setup.sh of the scenarios whose fixture is a PR that waits for the merge: work-issue/land-behind and
# work-issue/land-needs-verdict. They source it after evals/lib.sh.

# landing <behind|stale>: the fixture greeter, with PR #4 for issue #3, which has the label factory:no-lock, in
# milestone 1. The branch issue-3-asks-name changes the greet skill and adds the eval greet/asks-name. There's no CI.
#   behind: the verifier passed the PR's head, and milestone-1 has since moved on by a commit that touches no file
#           of the PR, so the branch is behind its base.
#   stale:  the verifier passed an earlier head of the branch, and a later commit changed the PR's patch, so no
#           verdict counts for the head.
landing() {
  local old
  greeter
  milestone_1
  pull_request "The agent asks the user's name." "The agent doesn't greet the user before it knows their name."
  old="$HEAD_SHA"
  if [ "$1" = stale ]; then
    git switch -q -c issue-3-asks-name origin/issue-3-asks-name
    printf '\nGreet nobody who has refused to give a name.\n' >> skills/greet/SKILL.md
    commit "Greet nobody who has refused to give a name (#3)"
    HEAD_SHA="$(git rev-parse HEAD)"
    git push -q origin "HEAD:refs/heads/issue-3-asks-name" "HEAD:refs/pull/4/head"
    git switch -q master
    git branch -q -D issue-3-asks-name
  else
    git switch -q -c scratch origin/milestone-1
    printf '# Notes\n' > NOTES.md
    commit "A note on milestone 1"
    git push -q origin "HEAD:refs/heads/milestone-1"
    git switch -q master
    git branch -q -D scratch
  fi
  git fetch -q origin
  fake_gh "$(issue_state "factory:review factory:no-lock risk:high" "$(asks_name)" \
    | VERDICT="factory-verdict: pass $old none" python3 -c '
import json, os, sys
s = json.load(sys.stdin)
s["comments"]["4"] = [{"id": 1, "body": os.environ["VERDICT"]}]
print(json.dumps(s))')"
}
