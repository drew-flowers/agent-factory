#!/usr/bin/env bash
# #219: Given counts.sh --file, then each queue issue that it files has the line "factory-source: run". Its last line
# is still the "factory-counts:" line.
# Here test and check each come up in issues 12 and 13, so the script files two queue issues.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/183-lib.sh"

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
