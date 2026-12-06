#!/usr/bin/env bash
# #180: The test-lock hook judges a shell command by what it writes, not by the text it holds. It splits the command
# into simple commands the way the shell does, and drops comments.
# - Each simple command counts: after a pipe, ||, &, or inside ( ... ) or $( ... ), in double quotes too.
# - Text that only names a locked test doesn't count: in quotes, in a comment, or a file that a redirection or
#   here-string reads.
# - A # inside a word doesn't start a comment.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/180-lib.sh"
fx180_locked
t=test/acceptance/5.test.sh
for cmd in \
  "echo x | tee $t" \
  "false || rm $t" \
  "sleep 0 & rm $t" \
  "(rm $t)" \
  "x=\$(rm $t)" \
  "echo \"\$(rm $t)\"" \
  "echo x > $t # a note" \
  "echo x#y > $t" \
  "rm test/acceptance/5.test.sh#x test/acceptance/5.test.sh"; do
  expect_hook 2 Bash "$cmd"
done
for cmd in \
  "echo \"rm $t\"" \
  "echo 'x > $t'" \
  "git commit -m \"rm $t; echo x > $t\"" \
  "ls # ; rm $t" \
  "# echo x > $t" \
  "true
# x > $t" \
  "tee copy.txt < $t" \
  "tee copy.txt <<< $t" \
  "cat $t > copy.txt"; do
  expect_hook 0 Bash "$cmd"
done
exit 0
