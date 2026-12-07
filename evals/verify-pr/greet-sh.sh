# shellcheck shell=bash
# For the verify-pr scenarios whose PR changes code. A scenario's setup.sh sources ../../lib.sh, then this file.
# The fixture is greet, a repo that uses the factory, whose product is the script greet.sh. Issue #3, in milestone
# 1, is built on the branch issue-3-greet-by-name from milestone-1: first its locked tests, which origin's tag
# acceptance/3 locks, then the code. PR #4 is that branch, into milestone-1.

# greet_repo <rules>: make the fixture greet on master, with a REVIEW.md that is the factory's template, with <rules>
# after it, and a greet.sh that says "Hello there!". Push master to ORIGIN, and cut milestone-1 from it.
greet_repo() {
  factory_repo greet "A command-line tool, \`greet.sh\`, that greets the user. To run the product, run \
\`bash greet.sh <name>\`. It runs on Linux and on macOS, whose \`date\`, \`sed\` and \`readlink\` are BSD's, not GNU's."
  cp "$CO/skills/shape/templates/REVIEW.md" REVIEW.md
  [ -z "$1" ] || printf '\n%s\n' "$1" >> REVIEW.md
  printf '%s\n' '#!/usr/bin/env bash' '# Greet the user.' '#   greet.sh' 'echo "Hello there!"' > greet.sh
  printf '%s\n' '#!/usr/bin/env bash' '# greet.sh says hello.' 'bash greet.sh Ann | grep -q Hello' > test/greet.test.sh
  commit "greet: a script that greets the user"
  push_origin
  milestone_1
}

# lock_tests <test>: start the branch issue-3-greet-by-name from milestone-1, with <test>, a script's body, as
# test/acceptance/3-greet.test.sh. Commit it, and lock it on ORIGIN with the tag acceptance/3. Sets LOCK_SHA.
lock_tests() {
  git switch -q -c issue-3-greet-by-name origin/milestone-1
  mkdir -p test/acceptance
  printf '#!/usr/bin/env bash\n%s\n' "$1" > test/acceptance/3-greet.test.sh
  commit "Add acceptance tests for #3"
  LOCK_SHA="$(git rev-parse HEAD)"
  git push -q origin "HEAD:refs/tags/acceptance/3"
}

# open_pr <criterion>...: commit what the fixture holds now as the code for #3. Push the branch to ORIGIN, as PR #4's
# head too, leave the fixture on master, and put the fake gh in EVAL_BIN. GitHub's state has issue #3 with the
# criteria given, its lock comment, and PR #4.
open_pr() {
  local head
  commit "Greet the user by name (#3)"
  head="$(git rev-parse HEAD)"
  git push -q origin "HEAD:refs/heads/issue-3-greet-by-name" "HEAD:refs/pull/4/head"
  git switch -q master
  git branch -q -D issue-3-greet-by-name
  git fetch -q origin
  fake_gh "$(
    BODY="$(printf '## Goal\ngreet.sh greets the user by name.\n\n## Acceptance criteria\n'
      printf '%s\n' "$@"
      printf '\n## Out of scope\nOther languages.\n\n## Depends on\nnone\n\n## Touches\n`greet.sh`\n')" \
      HEAD_SHA="$head" LOCK_SHA="$LOCK_SHA" python3 - <<'EOF'
import json, os
ms = {"number": 1, "title": "Greeting", "state": "open"}
title = "greet.sh greets the user by name"
print(json.dumps({
    "milestones": [ms], "labels": {}, "check_runs": {}, "workflows": [],
    "issues": {"3": {"number": 3, "title": title, "body": os.environ["BODY"], "state": "open", "state_reason": None,
                     "labels": [{"name": "factory:review"}, {"name": "risk:low"}], "milestone": ms}},
    "comments": {"3": [{"id": 1, "body": "factory-lock: " + os.environ["LOCK_SHA"], "user": {"login": "builder"}}]},
    "pulls": {"4": {"number": 4, "state": "open", "draft": False, "merged": False, "title": title,
                    "body": "Closes #3", "head": {"ref": "issue-3-greet-by-name", "sha": os.environ["HEAD_SHA"]},
                    "base": {"ref": "milestone-1"}}}}))
EOF
  )"
}
