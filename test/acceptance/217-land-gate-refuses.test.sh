#!/usr/bin/env bash
# shellcheck disable=SC2034 # expect_status, from the sourced library, reads STATUS.
# #217: Given a PR that the gate refuses, then land.sh prints each reason that the gate gave, and then one result:
# REFUSED if any reason isn't one of the two below, BEHIND if a reason says that the branch is behind its base, and
# NEEDS VERDICT if the only reasons are a missing verdict, or a verdict for an older lock or for no lock.
# The reasons are the gate's own words, from merge-gate.sh. The class "a verdict that doesn't count" has every
# reason that says "run verify-pr" after naming the verdict. Lines that come before the gate's header, such as the
# tail of a failed check, aren't reasons, even when they start with "- ".
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/217-lib.sh"
BEHIND="- branch is behind milestone-9: rebase it"
NOVERDICT="- no verdict for 0123456789abcdef0123456789abcdef01234567: run verify-pr"
NOLOCK="- the verdict names no lock: run verify-pr"
OLDER="- the verdict judged acceptance/5, and acceptance/5.1 is newer: run verify-pr"
OLDNONE="- the verdict judged none, and acceptance/5 is newer: run verify-pr"
NOTALOCK="- the verdict judged acceptance/7, which isn't a lock of issue #5 on origin: run verify-pr"
# one <expected result> <status> <reason>...: the gate refuses with the reasons, and land.sh gives the result.
one() {
  local want="$1" code="$2" reason
  shift 2
  ( source "$(dirname "$0")/../lib/factory.sh"
    source "$(dirname "$0")/217-lib.sh"
    land_repo
    play gate 1 1 "GATE: NOT READY" "$@"
    land 9
    expect_status "$code"
    expect_result "$want"
    for reason in "$@"; do expect_line "$reason"; done
    expect_calls "ci 9;gate 9;"
  ) || { echo "with the reasons: $*" >&2; exit 1; }
}
one BEHIND 5 "$BEHIND"
one "NEEDS VERDICT" 6 "$NOVERDICT"
one "NEEDS VERDICT" 6 "$NOLOCK"
one "NEEDS VERDICT" 6 "$OLDER"
one "NEEDS VERDICT" 6 "$OLDNONE"
one "NEEDS VERDICT" 6 "$NOTALOCK"
one "NEEDS VERDICT" 6 "$OLDER" "$NOVERDICT"
one BEHIND 5 "$BEHIND" "$NOVERDICT"
one BEHIND 5 "$NOLOCK" "$BEHIND"
one BEHIND 5 "- branch is behind main: rebase it"
for other in "- verifier said: fail" "- CI failed: check (failure)" "- locked test changed: test/acceptance/5.test.sh" \
  "- PR targets main, but issue #5 belongs on milestone-9" "- no acceptance tests locked (acceptance/5 is missing)" \
  "- PR is a draft" "- the verifier's verdict is wrong" "- this gate's skills/work-issue/tools/trunk.sh isn't main's copy: run the gate from a worktree of origin/main" \
  "- can't read the CI runs of 0123456789abcdef0123456789abcdef01234567"; do
  one REFUSED 1 "$other"
  one REFUSED 1 "$BEHIND" "$other"
  one REFUSED 1 "$NOVERDICT" "$other"
  one REFUSED 1 "$other" "$BEHIND" "$NOVERDICT"
done
# A line under the header that isn't a reason is a refusal that land.sh can't sort.
( source "$(dirname "$0")/../lib/factory.sh"
  source "$(dirname "$0")/217-lib.sh"
  land_repo
  play gate 1 1 "GATE: NOT READY" "$BEHIND" "something else"
  land 9
  expect_status 1
  expect_result REFUSED
) || exit 1
# Lines before the header don't count.
( source "$(dirname "$0")/../lib/factory.sh"
  source "$(dirname "$0")/217-lib.sh"
  land_repo
  play gate 1 1 "- an old failure of the check" "- locked test changed: x" "GATE: NOT READY" "$BEHIND"
  land 9
  expect_status 5
  expect_result BEHIND
  expect_line "- an old failure of the check"
) || exit 1
# A refusal with no header, whatever it lists, is one that land.sh can't sort.
for out in "can't fetch PR 9" "GATE: MERGE NOT FINISHED" "merge failed"; do
  ( source "$(dirname "$0")/../lib/factory.sh"
    source "$(dirname "$0")/217-lib.sh"
    land_repo
    play gate 1 1 "$out" "- close issue #5" "$BEHIND"
    land 9
    expect_status 1
    expect_result REFUSED
  ) || { echo "with the gate's output '$out'" >&2; exit 1; }
done
# A header with no reason, and a gate that stops in another way than 0, 1 and 2.
( source "$(dirname "$0")/../lib/factory.sh"
  source "$(dirname "$0")/217-lib.sh"
  land_repo
  play gate 1 1 "GATE: NOT READY"
  land 9
  expect_status 1
  expect_result REFUSED
) || exit 1
for rc in 3 64 127 130; do
  ( source "$(dirname "$0")/../lib/factory.sh"
    source "$(dirname "$0")/217-lib.sh"
    land_repo
    play gate 1 "$rc" "GATE: NOT READY" "$BEHIND"
    land 9
    expect_status 1
    expect_result REFUSED
  ) || { echo "with the gate's exit status $rc" >&2; exit 1; }
done
exit 0
