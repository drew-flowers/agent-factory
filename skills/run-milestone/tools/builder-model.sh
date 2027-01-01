#!/usr/bin/env bash
# builder-model.sh <N>: print one line, the model of the next builder of issue <N> that run-milestone starts.
# The fail verdicts of issue <N> are the "factory-verdict: fail" lines in the comments of its PRs,
# open or closed: the PRs from a branch issue-<N>-<slug>.
#   - Fewer than two fail verdicts: FACTORY_BUILDER_MODEL as it is, or sonnet when that is unset or empty.
#   - Two fail verdicts or more: session. run-milestone then gives the builder no model of its own, so it runs on the
#     session's model.
#   exit 0  it printed the line
#   exit 1  bad arguments; it prints its usage
#   exit 2  a call to GitHub failed; it names the call, and prints no line
# Run it in the repo's clone. Runs on macOS's bash 3.2.
set -u
source "$(dirname "${BASH_SOURCE[0]}")/github-read.sh"
N="${1:-}"
[ $# = 1 ] && whole_number "$N" above-0 no-leading-zeros >/dev/null || { echo "usage: builder-model.sh <issue number>" >&2; exit 1; }
R="repos/{owner}/{repo}"

pulls="$(pull_heads)" || exit 2
fails=0
for pr in $(on_issue_branch "$N" <<<"$pulls"); do
  lines="$(get "$R/issues/$pr/comments?per_page=100" "$(fail_verdict_def)"'.[] | (.body // "") | split("\n")[]
    | sub("\r$"; "") | select(is_fail_verdict)')" || exit 2
  fails=$((fails + $(grep -c . <<<"$lines")))
done
if [ "$fails" -ge 2 ]; then echo session; else echo "${FACTORY_BUILDER_MODEL:-sonnet}"; fi
