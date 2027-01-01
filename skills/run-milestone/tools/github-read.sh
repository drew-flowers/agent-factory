# shellcheck shell=bash
# How a script reads from GitHub. counts.sh and its parts, pick-batch.sh, builder-model.sh,
# ../../work-issue/tools/decision.sh and ../../shape/tools/github-write.sh source this file. It sets SELF, the name of
# the script that sources it, for that script's messages. It sources issue-section.sh, issue-branch.sh,
# verdict-line.sh and whole-number.sh of ../../work-issue/tools. Runs on macOS's bash 3.2.
SELF="$(basename "$0")"
for part in issue-section.sh issue-branch.sh verdict-line.sh whole-number.sh; do
  source "$(dirname "${BASH_SOURCE[0]}")/../../work-issue/tools/$part" || exit 2
done

# get <path> <jq>: every page of GET <path>, through <jq>. On failure, it names the call, and returns 2.
get() {
  gh api --paginate "$1" --jq "$2" || { echo "$SELF: GitHub call failed: GET $1" >&2; return 2; }
}

# pull_heads: print "<number> <head branch>" for each PR, open or closed. On a failed call, it returns 2.
pull_heads() { get "repos/{owner}/{repo}/pulls?state=all&per_page=100" '.[] | "\(.number) \(.head.ref)"'; }

# on_issue_branch <issue>: from lines "<value> <head branch>" on standard input, such as those of pull_heads, print
# the value of each PR of the issue's branch: a PR from a branch issue-<issue>-<slug>.
on_issue_branch() { awk -v n="$1" "$(issue_branch_awk)"'branch_issue($2) == n {print $1}'; }

# fail_verdict_def: print the jq function is_fail_verdict, for the front of a jq program. It reads one line of a
# comment, without its CR, and says whether it is the line of a fail verdict.
fail_verdict_def() { printf 'def is_fail_verdict: test("%s"); ' "$(verdict_pattern fail)"; }

# comment_kind_def: print the jq functions is_escalation and is_decision, for the front of a jq program. Each reads a
# comment's body, or null, and says whether the comment is one. The mark must be its first bytes.
comment_kind_def() {
  printf '%s' 'def is_escalation: (. // "") | startswith("factory-escalation:");
    def is_decision: (. // "") | startswith("factory-decision:"); '
}
