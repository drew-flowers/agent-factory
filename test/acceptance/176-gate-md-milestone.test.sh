#!/usr/bin/env bash
# #176: Given DOCS_DIR=docs and a passing risk:low PR into a milestone branch that adds notes.md, when the gate runs,
# then it merges and flags a reason that names notes.md.
# The reason says "Markdown". Other cases add Markdown files outside docs that a check on the name could miss: in a
# folder whose name starts with "docs", a file docs.md, in a docs folder that isn't at the root, at depth, and with
# spaces.
source "$(dirname "$0")/../lib/factory.sh"
run_case() {
  ( source "$(dirname "$0")/../lib/factory.sh"
    source "$(dirname "$0")/176-lib.sh"
    md_repo off docs
    md_pr milestone-2 add "$1"
    fx_gate 9
    expect_md_flag "$1"
  ) || { echo "in the case: a PR that adds $1" >&2; exit 1; }
}
run_case notes.md
run_case docs-old/notes.md
run_case docs.md
run_case src/docs/notes.md
run_case a/b/c/notes.md
run_case "my notes/new notes.md"
exit 0
