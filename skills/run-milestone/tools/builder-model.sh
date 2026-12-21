#!/usr/bin/env bash
# builder-model.sh <N>: print one line, the model of the next builder of issue <N> that run-milestone starts.
# The fail verdicts of issue <N> are the lines that start with "factory-verdict: fail " in the comments of its PRs,
# open or closed: the PRs from a branch issue-<N>-<slug>.
#   - Fewer than two fail verdicts: FACTORY_BUILDER_MODEL as it is, or sonnet when that is unset or empty.
#   - Two fail verdicts or more: session. run-milestone then gives the builder no model of its own, so it runs on the
#     session's model.
#   exit 0  it printed the line
#   exit 1  bad arguments; it prints its usage
#   exit 2  a call to GitHub failed; it names the call, and prints no line
# Run it in the repo's clone. Runs on macOS's bash 3.2.
set -u
N="${1:-}"
[ $# = 1 ] && [[ "$N" =~ ^[1-9][0-9]*$ ]] || { echo "usage: builder-model.sh <issue number>" >&2; exit 1; }
R="repos/{owner}/{repo}"

# get <path> <jq>: every page of GET <path>, through <jq>. On failure, it names the call, and returns 2.
get() {
  gh api --paginate "$1" --jq "$2" || { echo "builder-model.sh: GitHub call failed: GET $1" >&2; return 2; }
}

# The fail verdicts of each PR of the issue add up across its PRs, open or closed.
prs="$(get "$R/pulls?state=all&per_page=100" ".[] | select(.head.ref | startswith(\"issue-$N-\")) | .number")" || exit 2
fails=0
for pr in $prs; do
  lines="$(get "$R/issues/$pr/comments?per_page=100" '.[].body // ""')" || exit 2
  k="$(printf '%s\n' "$lines" | tr -d '\r' | grep -c '^factory-verdict: fail ')"
  fails=$((fails + k))
done
if [ "$fails" -ge 2 ]; then echo session; else echo "${FACTORY_BUILDER_MODEL:-sonnet}"; fi
