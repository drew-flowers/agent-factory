#!/usr/bin/env bash
# #115: Given a python3 -c command that edits .github/workflows/factory-cleanup.yml, whose text names
# acceptance/<N> and --delete, when the hook judges it, then the hook allows it.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/115-lib.sh"
fx115_locked
f=.github/workflows/factory-cleanup.yml
fx115_expect 0 "python3 -c \"
import pathlib
p = pathlib.Path('$f')
t = p.read_text()
t = t.replace('git push origin --delete \\\"acceptance/\$n\\\"', 'git push origin --delete \\\"refs/heads/acceptance/<N>\\\"')
p.write_text(t)
\""
fx115_expect 0 "python3 -c 'import pathlib; p = pathlib.Path(\"$f\"); p.write_text(p.read_text().replace(\"acceptance/<N>\", \"acceptance/<N> --delete\"))'"
fx115_expect 0 "python3 -c 'import sys; open(sys.argv[1], \"a\").write(\"# git push --force origin --delete refs/tags/acceptance/<N>\\n\")' $f && git diff $f"
exit 0
