#!/usr/bin/env bash
# shellcheck disable=SC2034 # expect_status, from the sourced library, reads STATUS.
# #104: Given a repo with no CLAUDE.md, when setup.sh runs, then the first line of the new CLAUDE.md is
# "## Factory".
source "$(dirname "$0")/../lib/factory.sh"
fx_new_repo
[ ! -e "$WORK/CLAUDE.md" ] || fail "the repo has a CLAUDE.md before setup.sh runs"
fx_setup
expect_status 0
[ -f "$WORK/CLAUDE.md" ] || fail "setup.sh didn't write CLAUDE.md"
first="$(head -n 1 "$WORK/CLAUDE.md")"
[ "$first" = "## Factory" ] || fail "the first line of CLAUDE.md is '$first', not '## Factory'"
exit 0
