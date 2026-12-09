#!/usr/bin/env bash
# #16: Given setup.sh runs in a new repo, then the "## Factory" section that it adds to CLAUDE.md contains
# the word trunk, BASE_BRANCH and trunk.sh. The word trunk counts only outside trunk.sh.
source "$(dirname "$0")/../lib/factory.sh"
fx_new_repo
fx_setup
expect_status 0
[ -f "$WORK/CLAUDE.md" ] || fail "setup.sh made no CLAUDE.md"
section="$(tr -d '\r' < "$WORK/CLAUDE.md" | awk '/^## Factory[[:space:]]*$/ { f = 1; print; next } f && /^## / { exit } f')"
[ -n "$section" ] || fail "CLAUDE.md has no ## Factory section"
sed 's/trunk\.sh//g' <<<"$section" | grep -qiw trunk || fail "the Factory section doesn't use the word trunk"
grep -qw BASE_BRANCH <<<"$section" || fail "the Factory section doesn't name BASE_BRANCH"
grep -qF trunk.sh <<<"$section" || fail "the Factory section doesn't name trunk.sh"
