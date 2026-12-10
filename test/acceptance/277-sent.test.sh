#!/usr/bin/env bash
# #277: Given files to audit, when audit.sh runs, then claude receives what the arguments name, and runs as asked:
# - claude receives the file's text and the standards, and runs with no tools, with no session persistence and
#   with a system prompt that audit.sh gives.
# - with no FACTORY_AUDIT_MODEL, audit.sh asks claude for Haiku. With FACTORY_AUDIT_MODEL=<model>, it asks for
#   <model>, whole, even with a space or a leading dash in it.
# - given <file>:<from>-<to>, audit.sh sends only those lines, and a finding names its line number in the whole
#   file. Leading zeros in the range don't change it.
# - with --case <file>, claude receives the case's State and Criterion sections with the text. A case file with no
#   "## State" section, or no "## Criterion" section, is an error that names the file.
# - file names with a space, a quote or a leading dash work as other names do, with a range and as a case.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/277-lib.sh"
fx_text skill.md '# A skill' '' 'Run the check before you push.' 'Report each failure to the owner.'
fx_answer none
audit_run skill.md
expect_status 0
claude_got "$CO/skill.md"
STANDARDS="$ROOT/skills/audit/standards.md"
[ -s "$STANDARDS" ] || fail "no standards at $STANDARDS"
claude_got "$STANDARDS"
claude_has_arg -p
claude_has_arg --no-session-persistence
tools="$(claude_arg_after --tools)" || fail "claude had no --tools argument"
[ -z "$tools" ] || fail "claude's tools aren't none: --tools '$tools'"
prompt="$(claude_arg_after --system-prompt)" || fail "claude had no --system-prompt argument"
[ -n "$(printf '%s' "$prompt" | tr -d '[:space:]')" ] || fail "claude's system prompt is empty"

fx_text skill.md 'Run the check.'
audit_run skill.md
expect_status 0
m="$(claude_arg_after --model)" || fail "claude had no --model argument"
[ "$m" = haiku ] || fail "expected --model haiku, got --model '$m'"
for want in claude-opus-5-5 'my model' -m sonnet; do
  FACTORY_AUDIT_MODEL="$want" audit_run skill.md
  expect_status 0
  m="$(claude_arg_after --model)" || fail "FACTORY_AUDIT_MODEL='$want': claude had no --model argument"
  [ "$m" = "$want" ] || fail "FACTORY_AUDIT_MODEL='$want': got --model '$m'"
done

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

fx_text skill.md 'Run the check before you push.'
fx_text case.md '# A case' '' '## State' '' 'The check is slow today.' '' '## Criterion' '' \
  'A reader that keeps to the letter runs the check.'
fx_answer none
audit_run --case case.md skill.md
expect_status 0
expect_stdout 'audit: none'
claude_got "$CO/skill.md"
claude_got_text 'The check is slow today.'
claude_got_text 'A reader that keeps to the letter runs the check.'
fx_text no-state.md '# A case' '' '## Criterion' '' 'A reader runs the check.'
fx_text no-criterion.md '# A case' '' '## State' '' 'The check is slow.'
fx_text statement.md '## Statement' '' 'The check is slow.' '' '## Criterion' '' 'A reader runs the check.'
fx_text deeper.md '### State' '' 'The check is slow.' '' '### Criterion' '' 'A reader runs the check.'
fx_text empty.md
for c in no-state.md no-criterion.md statement.md deeper.md empty.md; do
  audit_run --case "$c" skill.md
  expect_error "$c"
done
audit_run --case missing.md skill.md
expect_error missing.md

names=('a b.md' "it's.md" 'say "hi".md' '-x.md' '--y.md' '-' 'sub dir/-z .md')
fx_answer '2 | "Skip it when you like" | The reader decides.'
for n in "${names[@]}"; do
  fx_text "$n" 'Run the check.' 'Skip it when you like.'
  audit_run "$n"
  expect_status 1
  expect_stdout "audit: finding $n:2: \"Skip it when you like\": The reader decides."
  claude_got "$CO/$n"
  audit_run "$n:2-2"
  expect_status 1
  expect_stdout "audit: finding $n:2: \"Skip it when you like\": The reader decides."
done
fx_answer none
for c in '-c.md' "c'q.md" 'c d.md'; do
  fx_text "$c" '## State' '' "The state of $c." '' '## Criterion' '' 'A criterion for the case.'
  audit_run --case "$c" 'a b.md'
  expect_status 0
  claude_got_text "The state of $c."
done
exit 0
