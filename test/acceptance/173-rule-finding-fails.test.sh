#!/usr/bin/env bash
# shellcheck disable=SC2034 # expect_status, from the sourced library, reads STATUS.
# #173: Given .factory/rules/a.sh, an executable that prints `x.sh:1: bad: do y` and exits 1, when
# .factory/check.sh . runs, then its output has the line `a.sh: x.sh:1: bad: do y`, and the check exits 1.
# Each line that the rule prints has the name before it, a last line with no newline too.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/173-lib.sh"
fx_rule a.sh "printf 'x.sh:1: bad: do y\nz.sh:2: worse: do w'; exit 1"
run_check
expect_status 1
expect_line "a.sh: x.sh:1: bad: do y"
expect_line "a.sh: z.sh:2: worse: do w"
exit 0
