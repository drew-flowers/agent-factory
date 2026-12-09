#!/usr/bin/env bash
# #215: Given a new repo, when setup.sh runs, then the repo has a REVIEW.md that is the same as
# skills/shape/templates/REVIEW.md.
# "The repo has": at the root of the repo that setup.sh was given. "The same": byte for byte.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/215-lib.sh"
[ -s "$TEMPLATE" ] || fail "no skills/shape/templates/REVIEW.md, or it's empty"
fx_new_repo
fx_setup
expect_status 0
[ -f "$WORK/REVIEW.md" ] || fail "setup.sh didn't add REVIEW.md at the repo's root"
cmp -s "$WORK/REVIEW.md" "$TEMPLATE" || fail "REVIEW.md isn't the same as skills/shape/templates/REVIEW.md"
exit 0
