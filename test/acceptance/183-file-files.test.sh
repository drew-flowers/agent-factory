#!/usr/bin/env bash
# #183, #219: Given counts.sh --file <M>, then it files one queue issue for each cause that two issues of the
# milestone share, once, and each issue that it files records its source. The cases:
# #183: Given --file and a cause other than code or other in two issues of the milestone, then the script creates
# one queue issue labelled factory:needs-refinement. Its title names the cause and the milestone, and its body links
# each verdict comment with that cause.
# Here test is in issues 12 and 13. code and other are in both too, and check and tooling in one each, so only test
# gets an issue.
# #183: Given --file and a queue issue that an earlier run created for the same cause and milestone, open or closed,
# then the script creates no second one. A cause that comes up later in two issues still gets its own.
# #183: Given a cause in one issue only, then the script creates no queue issue for it, even when that issue's
# verdicts name it several times, on two PRs, or an issue of another milestone names it too.
# #219: Given counts.sh --file, then each queue issue that it files has the line "factory-source: run". Its last line
# is still the "factory-counts:" line.
# Here test and check each come up in issues 12 and 13, so the script files two queue issues.
# Each part starts from the same repo, saved once, with no issue, PR or tag.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/183-lib.sh"
fx_save repo

# A cause in two issues gets one queue issue.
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

# A second run files no second issue.
fx_restore repo
m_issue 12 8
m_issue 13 8
m_pr 30 issue-12-a
m_fail 30 101 test
m_pr 31 issue-13-b
m_fail 31 102 test

run_counts --file 8
expect_status 0
[ "$(posts_to_issues)" = 1 ] || fail "the first run should create one issue, not $(posts_to_issues)"
run_counts --file 8
expect_status 0
[ "$(posts_to_issues)" = 1 ] || fail "a second run created another issue while the first is open"

fx_state '.issues |= with_entries(if .value.number > 31 then .value.state = "closed"
  | .value.state_reason = "completed" else . end)'
run_counts --file 8
expect_status 0
[ "$(posts_to_issues)" = 1 ] || fail "a run created another issue after the first was closed"

m_fail 30 103 check
m_fail 31 104 check
run_counts --file 8
expect_status 0
[ "$(posts_to_issues)" = 2 ] || fail "check is now in two issues: expected a second issue, for it, got $(posts_to_issues)"

# A cause in one issue gets no queue issue.
fx_restore repo
m_issue 12 8
m_issue 13 8
m_issue 14 9
m_pr 30 issue-12-a closed
m_fail 30 101 check criterion test
m_pr 31 issue-12-a
m_fail 31 102 check criterion
m_fail 31 103 check
m_pr 32 issue-13-b
m_fail 32 104 code tooling
m_pr 33 issue-14-c
m_fail 33 105 test tooling

run_counts --file 8
expect_status 0
#              fail amend escal crit test check code tool other
expect_row '#12' 3 0 0 2 1 3 0 0 0
[ "$(posts_to_issues)" = 0 ] || fail "each cause is in one issue of the milestone, but the script created an issue"

# The source line of a filed issue.
fx_restore repo
m_issue 12 8
m_issue 13 8
m_pr 30 issue-12-a
m_fail 30 101 test check
m_pr 31 issue-13-b
m_fail 31 102 test
m_fail 31 103 check

run_counts --file 8
expect_status 0
[ "$(posts_to_issues)" = 2 ] || fail "expected two new issues, got $(posts_to_issues)"

for cause in test check; do
  new="$(jq -c --arg m "factory-counts: $cause milestone 8" \
    '[.issues[] | select(.number > 31 and ((.body // "") | split("\n") | index($m)))] | .[0]' "$FAKE_GH_STATE")"
  [ "$new" != null ] || fail "no new issue whose body has the line 'factory-counts: $cause milestone 8'"
  body="$(jq -r .body <<<"$new")"
  n="$(grep -cx 'factory-source: run' <<<"$body")"
  [ "$n" = 1 ] || fail "the issue for $cause has $n lines 'factory-source: run', not 1: $body"
  last="$(jq -r '.body | sub("\n+$"; "") | split("\n") | last' <<<"$new")"
  [ "$last" = "factory-counts: $cause milestone 8" ] \
    || fail "the last line of the issue for $cause isn't its factory-counts line: '$last'"
done

# A run after the issues exist files no second issue: the factory-counts line still marks each one.
run_counts --file 8
expect_status 0
[ "$(posts_to_issues)" = 2 ] || fail "a second run created another issue: $(posts_to_issues) in all"
exit 0
