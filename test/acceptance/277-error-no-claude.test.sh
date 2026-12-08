#!/usr/bin/env bash
# #277: With no claude on PATH, audit.sh exits 2 and says why.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/277-lib.sh"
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
