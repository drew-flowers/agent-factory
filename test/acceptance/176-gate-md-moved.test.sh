#!/usr/bin/env bash
# #176: Given a PR that moves a .md file to a path outside DOCS_DIR, then the gate flags the new path.
# DOCS_DIR=docs, and each PR goes into milestone-2. The flag is a reason that says "Markdown" and names the new path.
# The cases move a spec out of the docs, a Markdown file from outside the docs to another path outside them, and
# README.md with a line added on the way, which git still sees as a rename.
source "$(dirname "$0")/../lib/factory.sh"
run_case() {
  ( source "$(dirname "$0")/../lib/factory.sh"
    source "$(dirname "$0")/176-lib.sh"
    md_repo off docs
    md_pr milestone-2 move "$@"
    fx_gate 9
    expect_md_flag "$2"
  ) || { echo "in the case: a PR that moves $*" >&2; exit 1; }
}
run_case docs/specs/area.md notes/area.md
run_case notes/old.md archive/old.md
run_case README.md about/README.md changed
exit 0
