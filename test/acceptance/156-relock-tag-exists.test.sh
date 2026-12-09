#!/usr/bin/env bash
# #156: Given a branch with the lock commit and a code commit, and `acceptance/<N>` on origin, when
# `lock-tests.sh <N>` runs, then it posts no `factory-lock:` comment.
# The tag is at the lock commit: lightweight, annotated as by hand, only on origin so the clone hasn't fetched it,
# fetched into the clone too, or with an amendment acceptance/5.1 as well. Or it's at another commit.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/123-lib.sh"
source "$(dirname "$0")/144-lib.sh"
source "$(dirname "$0")/156-lib.sh"
run_case() { # <name>
  ( source "$(dirname "$0")/../lib/factory.sh"
    after_code one
    case "$1" in
      plain) git -C "$ORIGIN" tag acceptance/5 "$LOCK" ;;
      annotated) git -C "$ORIGIN" tag -a -m "by hand" acceptance/5 "$LOCK" ;;
      fetched) g tag acceptance/5 "$LOCK"; g push -q origin refs/tags/acceptance/5 ;;
      amended) git -C "$ORIGIN" tag acceptance/5 "$LOCK"; git -C "$ORIGIN" tag acceptance/5.1 "$HEAD_SHA" ;;
      elsewhere) git -C "$ORIGIN" tag acceptance/5 "$HEAD_SHA" ;;
    esac
    FACTORY_LOCK_WAIT=1 fx_lock 5
    [ -z "$(lock_comments)" ] || fail "a factory-lock: comment appeared: $(lock_comments)"
  ) || { echo "case: $1" >&2; exit 1; }
}
for c in plain annotated fetched amended elsewhere; do run_case "$c"; done
exit 0
