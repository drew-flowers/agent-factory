#!/usr/bin/env bash
# #183: Given a call to GitHub that fails, then the script exits 2 and names the call.
# Each call that a run with --file makes through gh fails in turn: the script exits 2, and its output names the
# call's path. Then git ls-remote of origin fails: it exits 2, and its output names git ls-remote.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/183-lib.sh"

m_issue 12 8
m_issue 13 8
m_pr 30 issue-12-a
m_fail 30 101 test
m_comment 12 102 "factory-escalation: stuck"
m_pr 31 issue-13-b
m_fail 31 103 test
m_tag acceptance/12.1
cp "$FAKE_GH_STATE" "$FX/start.json"

run_counts --file 8
expect_status 0
calls="$(jq -r '"\(.method) \(.path)"' "$FAKE_GH_LOG" | sort -u)"
[ -n "$calls" ] || fail "the script called no gh api"
grep -q '^POST ' <<<"$calls" || fail "the run created no queue issue: $calls"
while IFS= read -r call; do
  cp "$FX/start.json" "$FAKE_GH_STATE"
  re="^$(printf '%s' "$call" | sed 's/[][\.*^$?+(){}|/]/\\&/g')\$"
  FAKE_GH_FAIL="$re" run_counts --file 8
  cat "$OUT.err" >> "$OUT"
  [ "$STATUS" = 2 ] || fail "when '$call' fails, expected exit 2, got $STATUS"
  grep -qF -- "${call#* }" "$OUT" || fail "when '$call' fails, the output doesn't name it"
done <<<"$calls"

cp "$FX/start.json" "$FAKE_GH_STATE"
git -C "$WORK" remote set-url origin "$FX/no-such-repo.git"
run_counts --file 8
cat "$OUT.err" >> "$OUT"
expect_status 2
grep -q 'ls-remote' "$OUT" || fail "when git ls-remote fails, the output doesn't name it"
exit 0
