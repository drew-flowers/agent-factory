#!/usr/bin/env bash
# #154: Given this repo's .github/workflows/factory-cleanup.yml and the copy that setup.sh installs, then the two
# files are the same.
# "The copy that setup.sh installs": the file setup.sh writes to .github/workflows/factory-cleanup.yml in a new repo.
source "$(dirname "$0")/../lib/factory.sh"
fx_new_repo
fx_setup
expect_status 0
[ -f "$WORK/.github/workflows/factory-cleanup.yml" ] || fail "setup.sh didn't install factory-cleanup.yml"
cmp -s "$WORK/.github/workflows/factory-cleanup.yml" "$ROOT/.github/workflows/factory-cleanup.yml" \
  || fail "the copy setup.sh installs isn't the same file as .github/workflows/factory-cleanup.yml"
exit 0
