#!/usr/bin/env bash
# #488: audit.sh --base needs claude only when it has text to send. With no claude on PATH:
# - with --base, and named files that git diff <ref>...HEAD doesn't change, with or without --case, audit.sh prints
#   "audit: none" and exits 0. Such a file is a file that no commit changes, a file that only <ref> changes after the
#   merge base, and a file that HEAD changes and then changes back.
# - with --base, and a named file with a changed line among named files with none, audit.sh exits 2 and says that
#   claude is missing, with or without --case. 458-errors.test.sh checks a changed file alone.
# - without --base, audit.sh exits 2 and says that claude is missing, for a file with no changed line, an empty
#   file, and with --case. 277-input-errors.test.sh checks a file alone.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/277-lib.sh"
source "$(dirname "$0")/458-lib.sh"

repo_init
fx_text skill.md '## One' 'Run the check.' 'Push.'
fx_text same.md '## One' 'Run the check.'
fx_text later.md '## One' 'Run the check.'
fx_text back.md '## One' 'Run the check.'
fx_text case.md '## State' '' 'The check is slow.' '' '## Criterion' '' 'A reader runs the check.'
: > "$CO/empty.md"
commit fork
cg branch base
fx_text skill.md '## One' 'Run the check twice.' 'Push.'
fx_text back.md '## One' 'Skip the check.'
commit head
fx_text back.md '## One' 'Run the check.'
commit back
cg switch -q base
fx_text later.md '## One' 'Skip the check.'
commit later
cg switch -q -

nopath="$(no_claude_path)"
PATH="$nopath" command -v claude >/dev/null && fail "the test's PATH still has claude"

for args in 'same.md' 'later.md' 'back.md' 'same.md later.md back.md' '-- same.md' '--case case.md same.md' \
  '--case case.md -- same.md later.md back.md'; do
  read -r -a a <<< "$args"
  PATH="$nopath" audit_run --base base "${a[@]}"
  expect_status 0
  expect_stdout 'audit: none'
  [ ! -s "$OUT.stderr" ] || fail "--base base $args: expected nothing on stderr"
done

for args in 'same.md skill.md' 'later.md back.md skill.md' '--case case.md same.md skill.md'; do
  read -r -a a <<< "$args"
  PATH="$nopath" audit_run --base base "${a[@]}"
  expect_error claude
done

for args in 'same.md' 'empty.md' '--case case.md same.md'; do
  read -r -a a <<< "$args"
  PATH="$nopath" audit_run "${a[@]}"
  expect_error claude
done
exit 0
