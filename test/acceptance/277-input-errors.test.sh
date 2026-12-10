#!/usr/bin/env bash
# #277: Given arguments that audit.sh can't use, or no claude to ask, when audit.sh runs, then it exits 2 and says
# why:
# - a file that doesn't exist is an error: exit 2, with the reason, and claude doesn't run. So is a folder.
# - a range past the end of the file is an error: exit 2, with the reason, and claude doesn't run. A range that
#   ends on the last line isn't. A number too large for the shell is past the end too.
# - a range whose start is after its end is an error: exit 2, with the reason, and claude doesn't run.
# - with no claude on PATH, audit.sh exits 2 and says why.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/277-lib.sh"
fx_text skill.md 'Run the check.'
fx_answer none
audit_run missing.md
expect_error missing.md
[ ! -f "$FX/claude-stdin" ] || fail "claude ran for a file that doesn't exist"
audit_run skill.md missing.md
expect_error missing.md
audit_run missing.md:1-2
expect_error missing.md
mkdir -p "$CO/folder.md"
audit_run folder.md
expect_error folder.md

fx_text skill.md 'One.' 'Two.' 'Three.' 'Four.' 'Five.'
for r in 4-6 6-6 6-9 1-99999999999999999999999 99999999999999999999-99999999999999999999 4-2 5-1 2-01; do
  audit_run "skill.md:$r"
  expect_error skill.md
  [ ! -f "$FX/claude-stdin" ] || fail "claude ran for skill.md:$r"
done
for r in 5-5 1-5 3-3; do
  audit_run "skill.md:$r"
  expect_status 0
done

fx_text skill.md 'Run the check.'
# A PATH like this one, without claude: each folder that holds one becomes a copy that holds the rest.
nopath=""
i=0
IFS=: read -r -a dirs <<< "$PATH"
for d in "${dirs[@]}"; do
  [ -n "$d" ] || continue
  if [ -e "$d/claude" ]; then
    i=$((i + 1))
    mkdir -p "$FX/path-$i"
    for f in "$d"/*; do [ "${f##*/}" = claude ] || ln -s "$f" "$FX/path-$i/${f##*/}"; done
    d="$FX/path-$i"
  fi
  nopath="${nopath:+$nopath:}$d"
done
PATH="$nopath" command -v claude >/dev/null && fail "the test's PATH still has claude"
PATH="$nopath" audit_run skill.md
expect_error claude
exit 0
