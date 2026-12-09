#!/usr/bin/env bash
# #92: Given a PR that adds, changes or removes one of the docs, then the gate's output has a line that contains
# "touches the docs:" and names the file. The PR gets factory:flagged when it merges, as for a protected path.
# "The docs", with the default settings: files under docs/specs and docs/adrs, and docs/README.md and
# docs/roadmap.md. The trunk, main, already has one of each. Each case is a PR into milestone-2 that does one thing:
# adds a spec or an ADR, changes each of the 4 files, removes a spec, or renames an ADR out of docs/adrs. "Merges":
# the PR is merged and issue 5 has factory:flagged. A last case is a PR into the trunk that changes the roadmap:
# the gate sends it to the owner with the same line.
source "$(dirname "$0")/../lib/factory.sh"
# seed_docs: put one of each of the docs on main.
seed_docs() {
  fx_on main
  mkdir -p "$WORK/docs/specs" "$WORK/docs/adrs"
  echo "# Index" > "$WORK/docs/README.md"
  echo "# Roadmap" > "$WORK/docs/roadmap.md"
  echo "# A spec" > "$WORK/docs/specs/area.md"
  echo "# A decision" > "$WORK/docs/adrs/0001-one.md"
  fx_commit main "Add the docs"
}
# run_case <op> <path> [new path]: a PR into milestone-2 from issue-5-change that does <op> to <path>.
run_case() {
  ( source "$(dirname "$0")/../lib/factory.sh"
    fx_repo main off
    seed_docs
    fx_branch milestone-2
    fx_pr 5 9 milestone-2
    g switch -q "$BRANCH"
    case "$1" in
      add | change) mkdir -p "$(dirname "$WORK/$2")"; echo "new text" >> "$WORK/$2" ;;
      remove) g rm -q "$2" ;;
      rename) mkdir -p "$(dirname "$WORK/$3")"; g mv "$2" "$3" ;;
    esac
    fx_commit_here "$1 $2"
    fx_pr_open 5 9 milestone-2
    fx_state '.issues["5"].milestone = {number: 2, title: "Two"}
              | .issues["5"].labels = [{"name": "risk:low"}, {"name": "factory:review"}]'
    fx_gate 9
    expect_status 0
    expect_line "GATE: MERGED into milestone-2"
    grep -F "touches the docs:" "$OUT" | grep -qF "$2" || fail "no line has 'touches the docs:' and $2"
    state_is '.issues["5"].labels | map(.name) | index("factory:flagged") != null'
  ) || { echo "in the case: $*" >&2; exit 1; }
}
run_case add docs/specs/new-area.md
run_case add docs/adrs/0002-two.md
for f in docs/README.md docs/roadmap.md docs/specs/area.md docs/adrs/0001-one.md; do run_case change "$f"; done
run_case remove docs/specs/area.md
run_case rename docs/adrs/0001-one.md notes/0001-one.md
( source "$(dirname "$0")/../lib/factory.sh"
  fx_repo main on
  seed_docs
  fx_pr 5 9
  fx_pr_change 5 9 docs/roadmap.md "# Roadmap, changed"
  fx_gate 9 --dry-run
  expect_status 2
  expect_line "GATE: NEEDS OWNER"
  grep -F "touches the docs:" "$OUT" | grep -qF docs/roadmap.md || fail "no line has 'touches the docs:' and docs/roadmap.md"
) || { echo "in the case: a PR into the trunk" >&2; exit 1; }
exit 0
