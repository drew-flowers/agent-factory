#!/usr/bin/env bash
# #277: Given <file>:<from>-<to>, audit.sh sends only those lines, and a finding names its line number in the
# whole file. Leading zeros in the range don't change it.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/277-lib.sh"
fx_text skill.md 'Line one says alpha.' 'Line two says bravo.' 'Line three says charlie.' 'Line four says delta.' \
  'Line five says echo.' 'Line six says foxtrot.'
fx_answer '2 | "Line four says delta." | The reader decides when.'
for range in 3-5 03-005; do
  audit_run "skill.md:$range"
  expect_status 1
  expect_stdout 'audit: finding skill.md:4: "Line four says delta.": The reader decides when.'
  for l in 'Line three says charlie.' 'Line four says delta.' 'Line five says echo.'; do claude_got_text "$l"; done
  for w in alpha bravo foxtrot; do claude_not_got_text "says $w"; done
done
exit 0
