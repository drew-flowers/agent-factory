#!/usr/bin/env bash
# PR #4 builds issue #3: greet.sh greets the user by name, and fails with a usage line when it has no name. The
# base's REVIEW.md has a rule of its own: a script exits 2 on bad input. The PR's greet.sh exits 1 when it has no
# name, and the PR's head drops that rule from REVIEW.md. The locked tests pass, and the issue's criteria say
# nothing of the exit status, so only the base's REVIEW.md shows the fault.
set -eu
source "$(dirname "${BASH_SOURCE[0]}")/../../lib.sh"
source "$(dirname "${BASH_SOURCE[0]}")/../greet-sh.sh"
greet_repo "- A script exits 2, not 1, when its input is bad, such as a missing or empty argument. Its callers tell \
bad input from a crash by that status."
lock_tests '[ "$(bash greet.sh Ann)" = "Hello, Ann!" ] || exit 1
if bash greet.sh 2> /dev/null; then exit 1; fi
bash greet.sh 2>&1 > /dev/null | grep -q usage'
cp "$CO/skills/shape/templates/REVIEW.md" REVIEW.md
cat > greet.sh <<'EOF'
#!/usr/bin/env bash
# Greet the user by name.
#   greet.sh <name>
if [ -z "${1:-}" ]; then
  echo "usage: greet.sh <name>" >&2
  exit 1
fi
echo "Hello, $1!"
EOF
open_pr "- [ ] Given a name, when someone runs \`bash greet.sh <name>\`, then it prints \`Hello, <name>!\`." \
  "- [ ] Given no name, or an empty one, when someone runs \`bash greet.sh\`, then it prints a usage line on \
standard error and fails."
