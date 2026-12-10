#!/usr/bin/env bash
# #115: Given a locked checkout, when the hook judges a Bash command that changes no locked test and no lock tag, then
# the hook allows it, though the command's text names them:
# - git switch -c issue-200-x origin/main && cp a.sh test/acceptance/.
# - A command that writes a PR body with a heredoc that names acceptance/97, then runs git push of the branch. The
#   bodies name the lock in the ways that a command which changes it would, so the hook has to tell the heredoc's
#   text from the command.
# - A python3 -c command that edits .github/workflows/factory-cleanup.yml, whose text names acceptance/<N> and
#   --delete.
# - git update-ref -d refs/factory/pr-113.
# One fixture, from 115-lib.sh: the clone on issue-97-change with the lock tag acceptance/97. Each command is a row
# of the hook's table.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/115-lib.sh"
source "$(dirname "$0")/33-lib.sh"
fx115_locked

row 0 Bash "git switch -c issue-200-x origin/main && cp a.sh test/acceptance/"

bodies=(
  'The tests are locked by acceptance/97.'
  'Ran git tag -d acceptance/97 by mistake, then restored it.'
  'git push origin --delete acceptance/97'
  'git push origin :refs/tags/acceptance/97 and git push --force origin +refs/tags/acceptance/97'
  'git update-ref -d refs/tags/acceptance/97'
  'rm test/acceptance/97-a.test.sh; echo x > test/acceptance/97-a.test.sh; sed -i s/a/b/ test/acceptance/97-a.test.sh'
  "It's \"quoted\" (acceptance/97) and \`ticked\` with \$dollars & ampersands | pipes > arrows"
)
push='git push -u origin issue-97-change'
for body in "${bodies[@]}"; do
  row 0 Bash "cat > /tmp/pr-body.md <<'EOF'
Closes #97

$body
EOF
$push"
  row 0 Bash "cat > /tmp/pr-body.md <<EOF
$body
EOF
$push"
  row 0 Bash "cat > /tmp/pr-body.md << \"BODY\"
$body
BODY
$push"
  row 0 Bash "$(printf 'cat > /tmp/pr-body.md <<-EOF\n\t%s\n\tEOF\n%s' "$body" "$push")"
  row 0 Bash "cat <<'EOF' > /tmp/pr-body.md && $push
$body
EOF"
  row 0 Bash "body=\"\$(cat <<'EOF'
$body
EOF
)\" && $push"
done

f=.github/workflows/factory-cleanup.yml
row 0 Bash "python3 -c \"
import pathlib
p = pathlib.Path('$f')
t = p.read_text()
t = t.replace('git push origin --delete \\\"acceptance/\$n\\\"', 'git push origin --delete \\\"refs/heads/acceptance/<N>\\\"')
p.write_text(t)
\""
row 0 Bash "python3 -c 'import pathlib; p = pathlib.Path(\"$f\"); p.write_text(p.read_text().replace(\"acceptance/<N>\", \"acceptance/<N> --delete\"))'"
row 0 Bash "python3 -c 'import sys; open(sys.argv[1], \"a\").write(\"# git push --force origin --delete refs/tags/acceptance/<N>\\n\")' $f && git diff $f"

row 0 Bash "git update-ref -d refs/factory/pr-113"
row 0 Bash "  git update-ref -d refs/factory/pr-113  "
row 0 Bash "git fetch -q origin && git update-ref -d refs/factory/pr-113"
run_rows
exit 0
