#!/usr/bin/env bash
# #115: Given a command that writes a PR body with a heredoc that names acceptance/97, then runs git push of the
# branch, when the hook judges it, then the hook allows it. The bodies name the lock in the ways that a command
# which changes it would, so the hook has to tell the heredoc's text from the command.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/115-lib.sh"
fx115_locked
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
  fx115_expect 0 "cat > /tmp/pr-body.md <<'EOF'
Closes #97

$body
EOF
$push"
  fx115_expect 0 "cat > /tmp/pr-body.md <<EOF
$body
EOF
$push"
  fx115_expect 0 "cat > /tmp/pr-body.md << \"BODY\"
$body
BODY
$push"
  fx115_expect 0 "$(printf 'cat > /tmp/pr-body.md <<-EOF\n\t%s\n\tEOF\n%s' "$body" "$push")"
  fx115_expect 0 "cat <<'EOF' > /tmp/pr-body.md && $push
$body
EOF"
  fx115_expect 0 "body=\"\$(cat <<'EOF'
$body
EOF
)\" && $push"
done
exit 0
