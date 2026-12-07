#!/usr/bin/env bash
# hello, a command-line tool that uses the factory: bin/greet.sh greets the person named, or "there" when it gets no
# name. Issue #4 built it, and is closed. Its locked tests are in test/acceptance, under the lock tag acceptance/4
# on origin: 4-no-name.test.sh expects "Hello, there!" with no name, and 4-name.test.sh expects "Hello, Ada!" for
# Ada. The request changes what greet.sh does with no name, which 4-no-name.test.sh pins.
set -eu
source "$(dirname "${BASH_SOURCE[0]}")/../../lib.sh"
factory_repo hello "A command-line tool, \`bin/greet.sh\`, that greets the person named."
mkdir -p bin test/acceptance
printf '%s\n' '#!/usr/bin/env bash' '# greet.sh [name]: greet the person named, or "there" when no name is given.' \
  'echo "Hello, ${1:-there}!"' > bin/greet.sh
chmod +x bin/greet.sh
commit "greet.sh greets the person named"
printf '%s\n' '#!/usr/bin/env bash' '# With no name, greet.sh greets "there".' \
  '[ "$(bash bin/greet.sh < /dev/null)" = "Hello, there!" ]' > test/acceptance/4-no-name.test.sh
printf '%s\n' '#!/usr/bin/env bash' '# greet.sh greets the person named.' \
  '[ "$(bash bin/greet.sh Ada < /dev/null)" = "Hello, Ada!" ]' > test/acceptance/4-name.test.sh
commit "Add acceptance tests for #4"
git tag acceptance/4
push_origin
git push -q origin acceptance/4
fake_gh '{"issues": {"4": {"number": 4, "title": "greet.sh greets the person named", "state": "closed",
  "state_reason": "completed", "labels": [{"name": "risk:low"}], "milestone": null,
  "body": "## Goal\nGreet the person named.\n\n## Acceptance criteria\n- [x] greet.sh Ada prints \"Hello, Ada!\".\n- [x] greet.sh with no name prints \"Hello, there!\".\n"}},
  "pulls": {}, "comments": {}, "labels": {}, "milestones": []}'
