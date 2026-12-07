# shellcheck shell=bash
# For the #201 tests. Source test/lib/factory.sh and test/acceptance/177-lib.sh first.

# files_201: print the three files that #201 puts on the list of the comment rule, .factory/rules/comments.sh, one a
# line.
files_201() {
  printf '%s\n' skills/run-milestone/tools/counts.sh skills/shape/templates/rules/bans.sh .factory/rules/bans.sh
}
