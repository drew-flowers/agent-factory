# shellcheck shell=bash
# For the #116 tests. Source it after test/lib/factory.sh.
# The fake GitHub plays a repo's GitHub Actions workflows as GET repos/<o>/<r>/actions/workflows answers:
# {"total_count", "workflows": [{"id", "name", "path", "state"}]}. A workflow is active when its state is "active".
# GitHub's other states are disabled_manually, disabled_inactivity and disabled_fork. "A repo with CI" has at least
# one active workflow. "A poll" is one read of a commit's check runs. The issue is 5, and its PR is 9.

# shellcheck disable=SC2034 # The tests that source this read CIWAIT.
CIWAIT="$ROOT/skills/work-issue/tools/ci-wait.sh"

# ci_repo: a repo with PR 9, whose head (HEAD_SHA) has no check runs, and a gh on PATH in front of the fake gh
# (116-gh.sh) that plays the workflows and counts the polls.
ci_repo() {
  fx_repo main on
  fx_pr 5 9
  export FX116="$FX/116"
  mkdir -p "$FX116/bin"
  : > "$FX116/polls"
  printf '#!/usr/bin/env bash\nexec bash "%s" "$@"\n' "$ROOT/test/acceptance/116-gh.sh" > "$FX116/bin/gh"
  chmod +x "$FX116/bin/gh"
  export PATH="$FX116/bin:$PATH"
}

# workflows <json array of states>: the repo's workflows, one for each state, such as "active".
workflows() {
  jq -c 'to_entries | map({id: (.key + 1), name: "ci \(.key + 1)", path: ".github/workflows/ci\(.key + 1).yml",
    state: .value})' <<<"$1" > "$FX116/workflows.json" || fail "bad workflows: $1"
}

# runs_at <k> <json array>: from the k-th poll on, the head's check runs are <json array>, each
# {"name", "status", "conclusion"}.
runs_at() { printf '%s\n' "$2" > "$FX116/runs.$1"; }

# polls: how many polls ci-wait.sh made.
polls() { wc -l < "$FX116/polls" | tr -d ' '; }
