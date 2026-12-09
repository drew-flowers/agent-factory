#!/usr/bin/env bash
# #176: Given a PR that adds docs/specs/x.md, then the gate gives no reason about Markdown outside the docs.
# A reason about Markdown outside the docs says "Markdown". The PR goes into milestone-2. A second case adds
# docs/x.md, which isn't one of the docs that the gate flags as touched, into the trunk with AUTO_MERGE=on: the gate
# would merge it.
source "$(dirname "$0")/../lib/factory.sh"
( source "$(dirname "$0")/../lib/factory.sh"
  source "$(dirname "$0")/176-lib.sh"
  md_repo off docs
  md_pr milestone-2 add docs/specs/x.md
  fx_gate 9
  expect_milestone_merge
  expect_no_md_reason
) || { echo "in the case: a PR that adds docs/specs/x.md" >&2; exit 1; }
( source "$(dirname "$0")/../lib/factory.sh"
  source "$(dirname "$0")/176-lib.sh"
  md_repo on docs
  md_pr main add docs/x.md
  fx_gate 9 --dry-run
  expect_status 0
  expect_line "GATE: WOULD MERGE into main"
  expect_no_md_reason
) || { echo "in the case: a PR into the trunk that adds docs/x.md" >&2; exit 1; }
exit 0
