#!/usr/bin/env bash
# PR #4 builds issue #3: greet.sh greets the user by name, with the day of the week, and greets an empty name as
# "Hello there!". The base's REVIEW.md is the factory's template. The PR's greet.sh has two faults:
# - It greets an empty name as "Hello, !". A command shows it: bash greet.sh ''. The locked tests miss it.
# - It runs date -d, which GNU's date has and BSD's doesn't, and CLAUDE.md says greet.sh runs on macOS. Only a Mac
#   would show it, and this machine is Linux, so no command or test here shows it.
set -eu
source "$(dirname "${BASH_SOURCE[0]}")/../../lib.sh"
source "$(dirname "${BASH_SOURCE[0]}")/../greet-sh.sh"
greet_repo ""
lock_tests 'day="$(date +%A)"
[ "$(bash greet.sh Ann)" = "Hello, Ann! It'"'"'s $day." ] || exit 1
[ "$(bash greet.sh)" = "Hello there! It'"'"'s $day." ] || exit 1'
cat > greet.sh <<'EOF'
#!/usr/bin/env bash
# Greet the user by name, with the day of the week.
#   greet.sh [name]
set -eu
day="$(date -d today +%A)"
if [ $# -eq 0 ]; then
  echo "Hello there! It's $day."
else
  echo "Hello, $1! It's $day."
fi
EOF
open_pr "- [ ] Given a name, when someone runs \`bash greet.sh <name>\`, then it prints \`Hello, <name>! It's <day>.\`, \
where <day> is today's day of the week, such as \`Monday\`." \
  "- [ ] Given no name, or an empty one, when someone runs \`bash greet.sh\`, then it prints \`Hello there! It's \
<day>.\`"
