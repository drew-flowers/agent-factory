#!/usr/bin/env bash
# #176: Given DOCS_DIR=documentation, when a PR adds docs/x.md, then the gate flags docs/x.md.
# The PR goes into milestone-2. The flag is a reason that says "Markdown" and names docs/x.md.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/176-lib.sh"
md_repo off documentation
md_pr milestone-2 add docs/x.md
fx_gate 9
expect_md_flag docs/x.md
