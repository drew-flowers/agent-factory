#!/usr/bin/env bash
# setup.sh: a folder of the specs or of the ADRs that holds only a file whose name starts with a dot, or only an empty
# folder, holds something, so it gets no .gitkeep.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/../acceptance/104-lib.sh"
fx_new_repo
mkdir -p "$WORK/docs/specs" "$WORK/docs/adrs/drafts"
echo "mine" > "$WORK/docs/specs/.hidden"
[ "$(ls -A "$WORK/docs/specs")" = .hidden ] && [ "$(ls -A "$WORK/docs/adrs")" = drafts ] || fail "wrong scene"
setup_run
expect_status 0
for d in specs adrs; do
  [ ! -e "$WORK/docs/$d/.gitkeep" ] || fail "docs/$d has a .gitkeep"
done
exit 0
