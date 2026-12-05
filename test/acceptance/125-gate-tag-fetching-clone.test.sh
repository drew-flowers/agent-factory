#!/usr/bin/env bash
# #125: Given a tag-fetching clone and a PR with no fault, when the gate runs with --dry-run, then it prints
# "GATE: WOULD MERGE". When the gate runs, with --dry-run and then for real, then the clone's tags still name the
# same commits.
# "A tag-fetching clone" has remote.origin.tagOpt=--tags, and a tag at another commit than origin's tag of the
# same name. See 125-lib.sh.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/125-lib.sh"
fx_repo main on
fx_pr 5 9
tag_fetching_clone

fx_gate 9 --dry-run
expect_status 0
expect_line "GATE: WOULD MERGE into main"
expect_tags_kept

fx_gate 9
expect_status 0
expect_line "GATE: MERGED into main"
expect_tags_kept
exit 0
