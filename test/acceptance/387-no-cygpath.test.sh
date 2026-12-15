#!/usr/bin/env bash
# #387: Given no cygpath on PATH, as on Linux and macOS, when audit.sh runs, then it gives python3 each path as the
# caller wrote it: a relative path, an absolute path, an absolute path with a range, and the case file's absolute
# path. The absolute paths hold a space and a quote.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/277-lib.sh"
source "$(dirname "$0")/387-lib.sh"
if PATH="$FX/linux:$PATH" command -v cygpath >/dev/null 2>&1; then fail "this test needs a PATH with no cygpath"; fi

fx_text a.md 'Run the check before you push.'
fx_text "it's dir/b.md" 'Open the PR.' 'Skip the tests when you like.' 'Push the branch.'
fx_text case.md '## State' '' 'The tests are slow today.' '' '## Criterion' '' 'A reader runs the tests.'
fx_answer none
linux_run --case "$CO/case.md" a.md "$CO/it's dir/b.md" "$CO/it's dir/b.md:2-3"
expect_status 0
expect_stdout 'audit: none'
for p in a.md "$CO/it's dir/b.md" "$CO/it's dir/b.md:2-3" "$CO/case.md"; do python3_got "$p"; done
exit 0
