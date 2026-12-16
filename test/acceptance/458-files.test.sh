#!/usr/bin/env bash
# #458: audit.sh --base <ref> sends nothing for a file that git diff <ref>...HEAD doesn't change, and each line of a
# file that isn't at <ref>.
# - Given a file that git diff <ref>...HEAD doesn't change, when audit.sh --base <ref> names it, then the audit
#   sends nothing for that file: a file that no commit changed, and a file that a commit changed and a later commit
#   changed back. When no named file has a changed line, audit.sh prints "audit: none", exits 0, and doesn't run
#   claude, with or without --case.
# - Given a file that isn't at <ref>, when audit.sh --base <ref> names it, then each of its lines is a changed line:
#   from the root of the repo, and from a folder in it.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/277-lib.sh"
source "$(dirname "$0")/458-lib.sh"

repo_init
fx_text same.md '# Same' '' '## One' 'Run the check.'
fx_text back.md '# Back' '' '## One' 'Run the check.'
fx_text changed.md '# Changed' '## One' 'Run the check.' '## Two' 'Push.'
fx_text case.md '## State' '' 'The check is slow.' '' '## Criterion' '' 'A reader runs the check.'
commit base
cg branch base
fx_text back.md '# Back' '' '## One' 'Skip the check.'
commit 'a change'
fx_text back.md '# Back' '' '## One' 'Run the check.'
fx_text changed.md '# Changed' '## One' 'Run the check twice.' '## Two' 'Push.'
fx_text new.md '# New' 'Intro.' '## One' 'Run it.' '## Two' 'Push it.'
fx_text 'sub dir/new two.md' '## Only' 'Line.'
commit head

# nothing <args>...: audit.sh --base base <args> prints "audit: none", exits 0, and doesn't run claude.
nothing() {
  answers none
  audit_run --base base "$@"
  expect_status 0
  expect_stdout 'audit: none'
  expect_calls 0
}
nothing same.md
nothing same.md back.md
nothing --case case.md same.md back.md

answers none
audit_run --base base same.md changed.md back.md
expect_status 0
expect_stdout 'audit: none'
expect_calls 1
expect_message 1 HEAD 'changed.md sent 2-3 named 3'

answers none
audit_run --base base new.md
expect_status 0
expect_calls 1
expect_message 1 HEAD 'new.md sent 1-6 named 1-6'

answers none
audit_in "$CO/sub dir" --base base 'new two.md'
expect_status 0
expect_calls 1
IN="$CO/sub dir" expect_message 1 HEAD 'new two.md sent 1-2 named 1-2'
exit 0
