#!/usr/bin/env bash
# #387: Given Git Bash on Windows, played by a fake cygpath and a fake python3 first on PATH (see 387-lib.sh), when
# audit.sh runs, then it reads the standards, the case and the text, as it does on Linux:
# - on a text file, with no finding from claude, it prints "audit: none" and exits 0.
# - with --case <file> on two text files, one named by a relative path and one by an absolute path, claude gets the
#   standards, the case and both texts. The case file is named by an absolute path too.
# - when claude answers with a finding in the file that the absolute path names, the finding line names that file
#   as the caller wrote it, not in the Windows form. The absolute paths hold a space, a quote, an "=", bytes that
#   aren't UTF-8 and a newline at the end.
# - a text file named with a range, <file>:<from>-<to>, gives the same result as on Linux: the same output, the same
#   exit status and the same message to claude. A relative path, an absolute path, and an absolute path to a file
#   that exists and whose name ends in a range each do.
# - an error about a file names the path as the caller wrote it, not in the Windows form: a file or a case file that
#   doesn't exist, a folder, a range past the end of a file, and a case file with no sections.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/277-lib.sh"
source "$(dirname "$0")/387-lib.sh"

fx_text skill.md '# A skill' '' 'Run the check before you push.'
fx_answer none
win_run skill.md
expect_status 0
expect_stdout 'audit: none'
claude_got "$CO/skill.md"

fx_text a.md 'Run the check before you push.' 'Report each failure to the owner.'
fx_text 'sub dir/b.md' 'Open the PR.' 'Skip the tests when you like.'
fx_text case.md '# A case' '' '## State' '' 'The tests are slow today.' '' '## Criterion' '' \
  'A reader that keeps to the letter runs the tests.'
win_run --case "$CO/case.md" a.md "$CO/sub dir/b.md"
expect_status 0
expect_stdout 'audit: none'
claude_got "$ROOT/skills/audit/standards.md"
claude_got_text 'The tests are slow today.'
claude_got_text 'A reader that keeps to the letter runs the tests.'
claude_got "$CO/a.md"
claude_got "$CO/sub dir/b.md"

fx_answer '2 | "Skip the tests when you like" | The reader decides.'
win_run --case "$CO/case.md" a.md "$CO/sub dir/b.md"
expect_status 1
expect_stdout "audit: finding $CO/sub dir/b.md:2: \"Skip the tests when you like\": The reader decides."
for n in "it's.md" 'a=b.md' $'bad\xff.md' $'nl.md\n'; do
  fx_text "$n" 'Open the PR.' 'Skip the tests when you like.'
  win_run a.md "$CO/$n"
  expect_status 1
  expect_stdout "audit: finding $CO/$n:2: \"Skip the tests when you like\": The reader decides."
done

fx_text 'sub dir/r.md' 'Line one.' 'Skip the tests when you like.' 'Line three.' 'Line four.'
fx_text 'sub dir/r.md:3-4' 'Skip the tests when you like.' 'Line two.'
for arg in 'sub dir/r.md:2-3' "$CO/sub dir/r.md:2-3" "$CO/sub dir/r.md:3-4"; do
  audit_run "$arg"
  cp "$OUT.stdout" "$FX/linux.stdout"
  cp "$FX/claude-stdin" "$FX/linux.claude"
  linux_status="$STATUS"
  win_run "$arg"
  expect_status "$linux_status"
  cmp -s "$FX/linux.stdout" "$OUT.stdout" || fail "$arg: the output isn't the same as on Linux: $(cat "$FX/linux.stdout")"
  claude_ran
  cmp -s "$FX/linux.claude" "$FX/claude-stdin" || fail "$arg: claude didn't get the same message as on Linux"
done

fx_text skill.md 'One.' 'Two.' 'Three.'
fx_text empty.md
mkdir -p "$CO/folder.md"
# no_windows_form: the last run's reason holds no path in the Windows form.
no_windows_form() { ! grep -qF 'X:/' "$OUT.stderr" || fail "the reason names a path in the Windows form"; }
for arg in "$CO/missing.md" "$CO/missing.md:1-2" "$CO/folder.md" "$CO/skill.md:2-9"; do
  win_run "$arg"
  expect_error "${arg%:*-*}"
  no_windows_form
done
for c in "$CO/missing case.md" "$CO/empty.md"; do
  win_run --case "$c" skill.md
  expect_error "$c"
  no_windows_form
done
exit 0
