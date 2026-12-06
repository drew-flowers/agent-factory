#!/usr/bin/env bash
# #180: The test-lock hook finds what a simple command writes in the forms the shell allows:
# - a redirection that writes, wherever it is in the command;
# - the command after variable assignments, keywords, and commands that run the next one, such as sudo;
# - git's subcommand after git's own options, with their values.
# A first word that only looks like an assignment is the command.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/180-lib.sh"
fx180_locked
t=test/acceptance/5.test.sh
for cmd in \
  "> $t echo x" \
  "echo > $t x" \
  "A=1 > $t" \
  "> $t" \
  "echo x >> $t" \
  "echo x 2> $t" \
  "echo x &> $t" \
  "echo x >| $t" \
  "git status > $t" \
  "sudo echo x 1>> $t" \
  "sudo rm $t" "env rm $t" "command rm $t" "builtin rm $t" "exec rm $t" "nohup rm $t" "time rm $t" \
  "nice rm $t" "! rm $t" "{ rm $t; }" "A=1 rm $t" "A=1 B=2 rm $t" "sudo A=1 rm $t" \
  "if rm $t; then :; fi" "if true; then rm $t; fi" "if false; then :; elif rm $t; then :; fi" \
  "if false; then :; else rm $t; fi" "while rm $t; do :; done" "until rm $t; do :; done" \
  "for f in a; do rm $t; done" \
  "git -C . rm $t" "git -c core.x=y rm $t" "git --git-dir .git tag -d acceptance/5" \
  "git --work-tree . rm $t" "git --namespace n tag -d acceptance/5" "git --no-pager rm $t" \
  "git -P tag -d acceptance/5" "git --git-dir=.git update-ref -d refs/tags/acceptance/5" \
  "git -C . -c a=b push origin :refs/tags/acceptance/5"; do
  expect_hook 2 Bash "$cmd"
done
expect_hook 0 Bash "./a=b rm $t"
exit 0
