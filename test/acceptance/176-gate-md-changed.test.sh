#!/usr/bin/env bash
# #176: Given a PR that changes an existing README.md, then the gate gives no reason about Markdown outside the docs.
# A reason about Markdown outside the docs says "Markdown". The cases: the README.md at the root, into milestone-2;
# the same into the trunk with AUTO_MERGE=on, where the gate would merge it; and notes/old.md, at depth.
source "$(dirname "$0")/../lib/factory.sh"
( source "$(dirname "$0")/../lib/factory.sh"
  source "$(dirname "$0")/176-lib.sh"
  md_repo off docs
  md_pr milestone-2 change README.md
  fx_gate 9
  expect_milestone_merge
  expect_no_md_reason
) || { echo "in the case: a PR into milestone-2 that changes README.md" >&2; exit 1; }
( source "$(dirname "$0")/../lib/factory.sh"
  source "$(dirname "$0")/176-lib.sh"
  md_repo on docs
  md_pr main change README.md
  fx_gate 9 --dry-run
  expect_status 0
  expect_line "GATE: WOULD MERGE into main"
  expect_no_md_reason
) || { echo "in the case: a PR into the trunk that changes README.md" >&2; exit 1; }
( source "$(dirname "$0")/../lib/factory.sh"
  source "$(dirname "$0")/176-lib.sh"
  md_repo off docs
  md_pr milestone-2 change notes/old.md
  fx_gate 9
  expect_milestone_merge
  expect_no_md_reason
) || { echo "in the case: a PR that changes notes/old.md" >&2; exit 1; }
exit 0
