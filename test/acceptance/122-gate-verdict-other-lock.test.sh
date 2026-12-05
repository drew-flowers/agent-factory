#!/usr/bin/env bash
# #122: Given a pass verdict for the head that names a lock that isn't on origin, or a lock of another issue, when
# the gate runs, then it exits 1.
# Each PR is otherwise ready: with the newest lock's name in the same verdict, the gate would merge it, and each
# case shows that first. So the name is the only reason to refuse.
source "$(dirname "$0")/../lib/factory.sh"

# refuses <newest lock> <name>...: the gate would merge on a verdict that names <newest lock>, and exits 1 on a
# verdict that names each <name> in its place. For the last <name>, it also runs for real, and the PR doesn't merge.
refuses() {
  local newest="$1" name
  shift
  fx_verdicts 9 "factory-verdict: pass $HEAD_SHA $newest"
  would_merge
  for name in "$@"; do
    fx_verdicts 9 "factory-verdict: pass $HEAD_SHA $name"
    fx_gate 9 --dry-run
    [ "$STATUS" = 1 ] || fail "the verdict names $name: expected exit status 1, got $STATUS"
  done
  refused
}

# The issue has no amendment, so the newest lock is acceptance/5. Origin has the locks of issues 6 and 50 too, at
# the commit of acceptance/5. Only the clone has acceptance/5.1, at the PR's head.
( source "$(dirname "$0")/../lib/factory.sh"
  source "$(dirname "$0")/122-lib.sh"
  locked_pr
  for other in acceptance/6 acceptance/50; do
    git -C "$WORK" push -q origin "refs/tags/acceptance/5^{commit}:refs/tags/$other" 2>/dev/null || fail "setup: push $other"
    [ "$(fx_tag "$other")" = "$(fx_tag acceptance/5)" ] || fail "setup: origin's $other isn't at the commit of acceptance/5"
  done
  g tag acceptance/5.1 "$HEAD_SHA"
  [ -z "$(fx_tag acceptance/5.1)" ] || fail "setup: origin has acceptance/5.1"
  refuses acceptance/5 acceptance/6 acceptance/50 acceptance/5.1 acceptance/7 acceptance/5.0 acceptance/05 \
    acceptance/5x 'acceptance/5.*' '.*' acceptance/ acceptance 5
) || { echo "case: an issue with no amendment" >&2; exit 1; }

# The issue has one amendment, so the newest lock is acceptance/5.1. Origin has no acceptance/5.2.
( source "$(dirname "$0")/../lib/factory.sh"
  source "$(dirname "$0")/122-lib.sh"
  locked_pr 1
  refuses acceptance/5.1 acceptance/5.2 acceptance/5x1 acceptance/5.01 acceptance/5.10 acceptance/5.1.0 \
    acceptance/6.1 'acceptance/5.[0-9]'
) || { echo "case: an issue with one amendment" >&2; exit 1; }
exit 0
