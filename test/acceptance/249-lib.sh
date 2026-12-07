# shellcheck shell=bash
# shellcheck disable=SC2034 # The tests read TEMPLATE and DOC.
# For the #249 tests. Source it after test/lib/factory.sh.
# "The template" is skills/shape/templates/principles.md. "The docs folder" of a repo is the folder that DOCS_DIR in
# its .factory/config names, or docs when it names none.

TEMPLATE="$ROOT/skills/shape/templates/principles.md"
DOC="$ROOT/docs/principles.md"

# principles_bytes <file> <words>: write a principles.md to <file> that holds <words>, with bytes that a careless
# reader changes: a byte that isn't valid UTF-8, a CRLF line end, a tab, leading spaces, and no newline at the end.
principles_bytes() {
  printf '# Principles\r\n\n## %s\n\nWhen:\tany time.\n  Rule: \377 keep it.\n\nlast line, no newline' "$2" > "$1"
}

# docs_dir_config <value>: give the clone a .factory/config from setup.sh's template, with a line DOCS_DIR=<value>.
# <value> is written as it is, so a value with a space comes quoted.
docs_dir_config() {
  mkdir -p "$WORK/.factory"
  { cat "$ROOT/skills/shape/templates/config"; printf 'DOCS_DIR=%s\n' "$1"; } > "$WORK/.factory/config"
}

# protected_of <config>: print the value of PROTECTED that the config file sets, as the gate reads it: it evals the
# file.
protected_of() {
  ( unset PROTECTED; eval "$(cat "$1")" >/dev/null 2>&1; printf '%s' "${PROTECTED-}" )
}

# principles_pr <config>: a repo whose main holds <config> as its .factory/config with AUTO_MERGE=on,
# docs/principles.md and a test, and PR 9 into main for issue 5, from branch issue-5-change, that changes only
# docs/principles.md. Issue 5 is risk:low and labelled factory:no-lock, with no lock tag on origin, so the PR needs
# no other file. The PR has the verdict "factory-verdict: pass <head> none". The test is there so that the check
# reports a result.
principles_pr() {
  fx_repo main on
  fx_on main
  sed 's/^AUTO_MERGE=.*/AUTO_MERGE=on/' "$1" > "$WORK/.factory/config"
  mkdir -p "$WORK/docs" "$WORK/test/unit"
  cp "$DOC" "$WORK/docs/principles.md"
  printf '#!/usr/bin/env bash\nexit 0\n' > "$WORK/test/unit/tool.test.sh"
  fx_commit main "Add the principles and a test"
  fx_issue_branch 5 main
  printf '\n## a-new-principle\n\nWhen: always.\nRule: Be kind.\nEnforced by: judgment.\nFrom: the owner.\n' \
    >> "$WORK/docs/principles.md"
  fx_commit_here "Change the principles"
  fx_pr_open 5 9 main
  fx_state '.issues["5"].labels = [{name: "risk:low"}, {name: "factory:review"}, {name: "factory:no-lock"}]'
  fx_verdicts 9 "factory-verdict: pass $HEAD_SHA none"
}
