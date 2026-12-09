#!/usr/bin/env bash
# #177: Given a listed shell script, the comment lines directly above a line such as `name() {` or
# `function name {` give no finding.
# Other spellings of a function line too, and a function inside a function. A comment with a blank line between it
# and the function isn't directly above it, so it gives a finding.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/177-lib.sh"
listed_sh
fx_file "$SH" "$(printf '%s\n' '#!/usr/bin/env bash' 'set -u' \
  '# a: what a takes.' '# And what it returns.' 'a() {' '  echo a' '}' \
  '# b: what b does.' 'function b {' '  echo b' '}' \
  '# c' 'c () {' '  echo c' '}' \
  '# d' 'function d() {' '  echo d' '}' \
  '# e' 'e_2() { echo e; }' \
  'outer() {' '  # inner: what inner does.' '  inner() {' '    echo i' '  }' '}' \
  '# far from f' '' 'f() {' '  echo f' '}')"
run_rule
expect_status 1
expect_lines 1
expect_finding "$SH" 28
exit 0
