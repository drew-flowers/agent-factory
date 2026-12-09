#!/usr/bin/env bash
# #144: Given a commit like a hand-made lock commit that changes only files in ACCEPTANCE_DIR, when
# `lock-tests.sh <N>` runs, then it pushes the branch and posts `factory-lock: <commit>` on issue N.
# The commit adds issue 5's test, and in some cases also: a test in a folder under ACCEPTANCE_DIR, a test whose
# name has a space, the deletion of an earlier test, or a changed mode of an earlier test. Or ACCEPTANCE_DIR is
# another folder, the issue has a milestone, or the branch is on origin already.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/123-lib.sh"
source "$(dirname "$0")/144-lib.sh"
run_case() { # <name>
  ( source "$(dirname "$0")/../lib/factory.sh"
    setup_case "$1"
    dir="$(dir_of_case "$1")"
    mkdir -p "$WORK/$dir"
    printf '#!/usr/bin/env bash\nexit 0\n' > "$WORK/$dir/5.test.sh"
    case "$1" in
      nested) mkdir -p "$WORK/$dir/deep"; printf '#!/usr/bin/env bash\nexit 0\n' > "$WORK/$dir/deep/5.test.sh" ;;
      spaced) printf '#!/usr/bin/env bash\nexit 0\n' > "$WORK/$dir/5 more.test.sh" ;;
      deletes) g rm -q "$dir/1.test.sh" ;;
      mode) chmod +x "$WORK/$dir/1.test.sh" ;;
    esac
    lock_commit
    [ "$1" != pushed ] || g push -q origin "$BRANCH"
    is_lock_commit
    [ -z "$(git -C "$WORK" diff --name-only "$SHA^" "$SHA" -- . ":(exclude,literal)$dir")" ] \
      || fail "setup: the commit changes a file outside $dir"
    fx_lock 5
    [ "$(git -C "$ORIGIN" rev-parse -q --verify "refs/heads/$BRANCH")" = "$SHA" ] \
      || fail "origin's $BRANCH isn't at the lock commit $SHA"
    jq -e --arg l "factory-lock: $SHA" '[(.comments["5"] // [])[] | .body | split("\n")[0] | rtrimstr("\r")]
                                        | index($l) != null' "$FAKE_GH_STATE" >/dev/null \
      || fail "no comment 'factory-lock: $SHA' on issue 5: $(fx_comments 5)"
  ) || { echo "case: $1" >&2; exit 1; }
}
for c in plain nested spaced deletes mode other-dir milestone pushed; do run_case "$c"; done
exit 0
