#!/usr/bin/env bash
# #228: Given an issue labelled factory:no-lock with no lock tag on origin, and a PR into a milestone branch that
# changes only Markdown files and files in EVALS_DIR, with a verdict "factory-verdict: pass <head> none", and the
# check and CI pass, when the gate runs, then it merges the PR and flags "issue #N has no locked tests".
# The PR changes README.md and notes/guide.md and adds evals/new.json. Other cases: a PR that changes only
# Markdown, one that changes only evals, one that removes a Markdown file and an eval, a passing CI run on the
# head, and lock tags of other issues on origin, which aren't locks of issue 5.
source "$(dirname "$0")/../lib/factory.sh"

# run_case <name> <setup>: <setup> runs in the clone on the issue branch, after nolock_branch's changes.
run_case() {
  ( source "$(dirname "$0")/../lib/factory.sh"
    source "$(dirname "$0")/228-lib.sh"
    nolock_repo off
    nolock_branch milestone-2
    (cd "$WORK" && eval "$2") || fail "setup: $2"
    nolock_open milestone-2
    fx_gate 9
    expect_flags "- issue #5 has no locked tests"
  ) || { echo "in the case: $1" >&2; exit 1; }
}
run_case "Markdown and evals" ':'
run_case "Markdown only" 'rm evals/new.json'
run_case "evals only" 'git checkout -q -- README.md notes/guide.md'
run_case "removes Markdown and an eval" 'git rm -q -f notes/guide.md evals/old.json'
run_case "other issues' lock tags" '
  for t in acceptance/50 acceptance/6 acceptance/15 acceptance/5x acceptance/05; do
    git push -q origin "origin/main:refs/tags/$t" 2>/dev/null || exit 1
  done'
( source "$(dirname "$0")/../lib/factory.sh"
  source "$(dirname "$0")/228-lib.sh"
  nolock_repo off
  nolock_branch milestone-2
  nolock_open milestone-2
  fx_check_runs "$HEAD_SHA" '[{"name": "check", "status": "completed", "conclusion": "success"}]'
  fx_gate 9
  expect_flags "- issue #5 has no locked tests"
) || { echo "in the case: CI passed on the head" >&2; exit 1; }
exit 0
