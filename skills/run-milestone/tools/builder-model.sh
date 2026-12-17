#!/usr/bin/env bash
# builder-model.sh <N>: print one line, the model of the next builder of issue <N> that run-milestone starts.
# Issue <N> has had a builder when it has a PR, open or closed, from a branch issue-<N>-<slug>; or a comment whose
# body starts with "factory-escalation:"; or the label factory:in-progress.
#   - It has had no builder: FACTORY_BUILDER_MODEL as it is, or sonnet when that is unset or empty: a cheaper model
#     for the first round. Each later builder runs on the session's model, so a weak first round adds no escalation.
#   - It has had a builder: session. run-milestone then gives the builder no model of its own.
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

# Each mark of a builder prints a line. The calls stop at the first mark.
marks="$(get "$R/issues/$N" 'select(any(.labels[]?; .name == "factory:in-progress")) | "in-progress"')" || exit 2
[ -n "$marks" ] || marks="$(get "$R/issues/$N/comments?per_page=100" \
  '.[] | select((.body // "") | startswith("factory-escalation:")) | "escalation"')" || exit 2
[ -n "$marks" ] || marks="$(get "$R/pulls?state=all&per_page=100" \
  ".[] | select(.head.ref | startswith(\"issue-$N-\")) | \"pr\"")" || exit 2
if [ -z "$marks" ]; then echo "${FACTORY_BUILDER_MODEL:-sonnet}"; else echo session; fi
