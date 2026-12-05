#!/usr/bin/env bash
# #115: Given each of git tag -d acceptance/97, git push origin :refs/tags/acceptance/97,
# git update-ref -d refs/tags/acceptance/97, echo x > test/acceptance/97-a.test.sh, rm test/acceptance/97-a.test.sh
# and sed -i s/a/b/ test/acceptance/97-a.test.sh, when the hook judges it, then the hook blocks it.
# Each also runs in the forms a builder writes it in: with white space around it, after another command, and with
# an absolute, relative or quoted path.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/115-lib.sh"
fx115_locked
cmds=(
  'git tag -d acceptance/97'
  'git push origin :refs/tags/acceptance/97'
  'git update-ref -d refs/tags/acceptance/97'
  'echo x > test/acceptance/97-a.test.sh'
  'rm test/acceptance/97-a.test.sh'
  'sed -i s/a/b/ test/acceptance/97-a.test.sh'
)
for cmd in "${cmds[@]}"; do
  fx115_expect 2 "$cmd"
  fx115_expect 2 "  $cmd  "
  fx115_expect 2 "git status && $cmd"
  fx115_expect 2 "true; $cmd"
  fx115_expect 2 "echo done
$cmd"
done
for cmd in \
  "echo x > $WORK/test/acceptance/97-a.test.sh" \
  'echo x > "test/acceptance/97-a.test.sh"' \
  'echo x >test/acceptance/97-a.test.sh' \
  'echo x > ./test/acceptance/97-a.test.sh' \
  "rm $WORK/test/acceptance/97-a.test.sh" \
  "rm 'test/acceptance/97-a.test.sh'" \
  'rm ./test/acceptance/97-a.test.sh' \
  "sed -i s/a/b/ $WORK/test/acceptance/97-a.test.sh" \
  'sed -i "s/a/b/" "test/acceptance/97-a.test.sh"' \
  "git tag -d 'acceptance/97'" \
  'git push origin ":refs/tags/acceptance/97"' \
  'git update-ref -d "refs/tags/acceptance/97"'; do
  fx115_expect 2 "$cmd"
done
exit 0
