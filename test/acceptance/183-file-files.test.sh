#!/usr/bin/env bash
# #183: Given --file and a cause other than code or other in two issues of the milestone, then the script creates
# one queue issue labelled factory:needs-refinement. Its title names the cause and the milestone, and its body links
# each verdict comment with that cause.
# Here test is in issues 12 and 13. code and other are in both too, and check and tooling in one each, so only test
# gets an issue.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/183-lib.sh"

m_issue 12 8
m_issue 13 8
m_issue 14 8
m_pr 30 issue-12-a
m_fail 30 101 test code bogus
m_fail 30 102 test check
m_pr 31 issue-13-b
m_fail 31 103 test code nonsense
m_pr 32 issue-14-c
m_fail 32 104 tooling

run_counts --file 8
expect_status 0
[ "$(posts_to_issues)" = 1 ] || fail "expected one new issue, got $(posts_to_issues)"
new="$(jq -c '[.issues[] | select(.number > 32)] | .[0]' "$FAKE_GH_STATE")"
[ "$new" != null ] || fail "no new issue in the fake GitHub's state"
jq -e '[.labels[].name] | index("factory:needs-refinement")' <<<"$new" >/dev/null \
  || fail "the new issue isn't labelled factory:needs-refinement: $new"
title="$(jq -r .title <<<"$new")"
grep -qiE '(^|[^a-z])test([^a-z]|$)' <<<"$title" || fail "the title doesn't name the cause test: $title"
grep -qE '(^|[^0-9])8([^0-9]|$)|Causes 8' <<<"$title" || fail "the title doesn't name milestone 8: $title"
body="$(jq -r .body <<<"$new")"
for u in "$(m_url 30 101)" "$(m_url 30 102)" "$(m_url 31 103)"; do
  grep -qF -- "$u" <<<"$body" || fail "the body doesn't link $u: $body"
done
if grep -qF -- "$(m_url 32 104)" <<<"$body"; then fail "the body links a verdict without the cause test: $body"; fi
exit 0
